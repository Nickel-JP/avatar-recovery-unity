#requires -Version 7.2
param(
    [Parameter(Mandatory)][string]$ZipPath,
    [Parameter(Mandatory)][string]$CertificatePath
)
$ErrorActionPreference = 'Stop'
# 配信ZIPの署名とは別に、内蔵モジュールの署名者とEditor用の読込条件も確認する。
$name = 'AvatarRecovery.WorldEvents.Integrated.dll'
$zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $ZipPath).Path)
$temporary = Join-Path ([IO.Path]::GetTempPath()) ("ar-world-events-" + [guid]::NewGuid().ToString('N') + '.dll')
$created = $false
try {
    foreach ($entryName in @("Editor/$name", "Editor/$name.meta", 'package.json')) {
        $items = @($zip.Entries | Where-Object { $_.FullName.Replace('\','/') -ieq $entryName })
        if ($items.Count -ne 1 -or $items[0].FullName -cne $entryName -or $items[0].Length -gt 1MB) {
            throw "Unexpected package entry: $entryName"
        }
    }
    function Read-ItemText([string]$Path) {
        $reader = [IO.StreamReader]::new($zip.GetEntry($Path).Open())
        try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
    }
    $package = Read-ItemText 'package.json' | ConvertFrom-Json
    if ('com.vrchat.worlds' -in $package.vpmDependencies.PSObject.Properties.Name -or
        'com.nickel-jp.avatar-recovery.world-events' -in $package.vpmDependencies.PSObject.Properties.Name) {
        throw 'Worlds and the legacy module must be optional.'
    }
    $meta = Read-ItemText "Editor/$name.meta"
    foreach ($rule in @('defineConstraints:\s+- UDON\s+isPreloaded:', 'isExplicitlyReferenced: 1',
                       'validateReferences: 1', 'Editor: Editor\s+second:\s+enabled: 1', 'Any:\s+second:\s+enabled: 0')) {
        if ($meta -notmatch $rule) { throw 'Unexpected World Events import settings.' }
    }
    [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry("Editor/$name"),$temporary,$false)
    $created = $true
    # 自己署名証明書が未登録の環境でも、検証済みのバイナリとの一致を必ず確認する。
    if ($package.version -cne '2.0.12' -or
        (Get-FileHash -Algorithm SHA256 -LiteralPath $temporary).Hash -ine '29906004bbc686007e16ba873e0ad081984968cbfac5e3bd5dc627e5b2e6953a') {
        throw 'The module differs from the verified 2.0.12 release.'
    }
    $sig = Get-AuthenticodeSignature -LiteralPath $temporary
    $cert = [Security.Cryptography.X509Certificates.X509Certificate2]::new((Resolve-Path -LiteralPath $CertificatePath).Path)
    try {
        if ($sig.Status -notin 'Valid','NotTrusted','UnknownError' -or !$sig.SignerCertificate -or
            $sig.SignerCertificate.Thumbprint -ne $cert.Thumbprint) { throw 'Invalid World Events signature.' }
    } finally { $cert.Dispose() }
    Write-Output 'Integrated World Events bytes, signer and import settings match the release.'
} finally {
    $zip.Dispose()
    if ($created) { [IO.File]::Delete($temporary) }
}
