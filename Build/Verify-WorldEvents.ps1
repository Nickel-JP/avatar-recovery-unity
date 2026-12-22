#requires -Version 7.2
param(
    [string]$Version = '2.0.10',
    [string]$Directory = (Split-Path -Parent $PSScriptRoot),
    [switch]$Flat
)
$ErrorActionPreference = 'Stop'
if ($Version -cnotmatch '^\d+\.\d+\.\d+$') { throw 'Invalid version' }
$base = 'com.nickel-jp.avatar-recovery'
$tgz = "packages/$base.world-events-$Version.tgz"
$checksums = "checksums/$base-$Version.sha256.txt"
function Get-ArtifactPath([string]$Name) {
    if ($Flat) { $Name = [IO.Path]::GetFileName($Name) }
    return (Join-Path $Directory $Name)
}
$certificatePath = Get-ArtifactPath 'certificates/avatar-recovery-self-signed-code-signing.cer'
# 既存の公開証明書と一致することを先に確かめる。
if ((Get-FileHash -LiteralPath $certificatePath -Algorithm SHA256).Hash -ne 'd813af4b0bd10a3e8948ab581fa213a67319064cc520caf5664bd004df2de14e') {
    throw 'Unexpected signing certificate'
}
$cert = [Security.Cryptography.X509Certificates.X509Certificate2]::new($certificatePath)
try {
    $rsa = [Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($cert)
    try {
        foreach ($target in @($checksums, $tgz)) {
            $path = Get-ArtifactPath $target
            $content = [IO.File]::ReadAllBytes($path)
            $sign = Get-Content -LiteralPath "$path.sig" -Raw | ConvertFrom-Json
            $hash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($content)).ToLowerInvariant()
            if ($sign.target -cne $target -or $sign.targetSha256 -cne $hash -or
                $sign.format -cne 'AvatarRecovery detached signature v1' -or
                $sign.algorithm -cne 'RSA-SHA256-PKCS1' -or $sign.signerThumbprint -ne $cert.Thumbprint -or
                !$rsa.VerifyData($content, [Convert]::FromBase64String($sign.signatureBase64), 'SHA256', [Security.Cryptography.RSASignaturePadding]::Pkcs1)) {
                throw "Verification failed for $target"
            }
            if ($target -ceq $checksums) { $inventory = [Text.Encoding]::UTF8.GetString($content) }
        }
        $entries = @($inventory -split '\r?\n' | Where-Object { $_.EndsWith("  $tgz", [StringComparison]::Ordinal) })
        if ($entries.Count -ne 1 -or $entries[0] -cne "$hash  $tgz") { throw 'World Events checksum mismatch' }
        Write-Output "World Events $Version verified: $hash"
    } finally { if ($rsa) { $rsa.Dispose() } }
} finally { $cert.Dispose() }
