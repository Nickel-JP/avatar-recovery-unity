param(
    [string]$Version = "1.2.9",
    [string]$PreviousVersion = "1.2.8",
    [string]$LiteralContractBaselinePath = "",
    [string]$PackageId = "com.nickel-jp.avatar-recovery",
    [string]$BaseUrl = "https://nickel-jp.github.io/avatar-recovery-unity",
    [string]$UnityExe = "C:\Program Files\Unity\Hub\Editor\2022.3.22f1\Editor\Unity.exe",
    [string]$UnityCompileProjectRoot = "",
    [string]$UnityCompileSeedProjectRoot = "",
    [string]$UnityCompileAllowedRoot = "",
    [ValidateSet("Batch", "GuiReceipt")]
    [string]$UnityCompileMode = "Batch",
    [ValidateRange(60, 86400)]
    [int]$UnityGuiCompileTimeoutSeconds = 7200,
    [string]$ResumeGuiCompileReceiptPath = "",
    [string]$BackupRoot = "",
    [string]$ObfuscarToolVersion = "2.2.50",
    [string]$ObfuscarExe = "",
    [string]$SignToolExe = "",
    [string]$CodeSigningCertificateThumbprint = $env:AVATAR_RECOVERY_CODE_SIGNING_THUMBPRINT,
    [string]$CodeSigningCertificatePath = $env:AVATAR_RECOVERY_CODE_SIGNING_CERT_PATH,
    [string]$CodeSigningCertificatePasswordEnv = "AVATAR_RECOVERY_CODE_SIGNING_PASSWORD",
    [ValidateSet("CurrentUser", "LocalMachine")]
    [string]$CodeSigningCertificateStoreLocation = "CurrentUser",
    [string]$CodeSigningCertificateStoreName = "My",
    [string]$TimestampUrl = "http://timestamp.digicert.com",
    [ValidateSet("SelfSigned", "SignPath", "Manual")]
    [string]$SigningMode = "SelfSigned",
    [string]$SignPathOrganizationId = $env:SIGNPATH_ORGANIZATION_ID,
    [string]$SignPathProjectSlug = $env:SIGNPATH_PROJECT_SLUG,
    [string]$SignPathSigningPolicySlug = $env:SIGNPATH_SIGNING_POLICY_SLUG,
    [string]$SignPathApiToken = $env:SIGNPATH_API_TOKEN,
    [string]$SignPathExpectedCertificateThumbprint = $env:SIGNPATH_CERTIFICATE_THUMBPRINT,
    [string]$AssetRipperZip = $env:AVATAR_RECOVERY_ASSETRIPPER_ZIP,
    [string]$TextureArrayRustCargoLock = "",
    [string]$TextureArrayRustRegistryRoot = "",
    [string]$TextureArrayRustToolchainRoot = "",
    [switch]$RequireTextureArrayPayload,
    [switch]$DisableSelfSignedCertificate,
    [switch]$TrustSelfSignedCertificateForAuthenticode,
    [switch]$SkipUnityCompile,
    [switch]$AllowUnsignedPackage,
    [switch]$DisableRuntimeIntegrityGuard,
    [switch]$DisableAntiDebug,
    [switch]$DisableCecilStringEncryption,
    [switch]$DisableCecilControlFlowObfuscation,
    [switch]$DisableAntiDecompile
)

$ErrorActionPreference = "Stop"
if (Get-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Global -ErrorAction SilentlyContinue) {
    $Global:PSNativeCommandUseErrorActionPreference = $false
}

$RepoRoot = $PSScriptRoot
$ResumeGuiCompile = -not [string]::IsNullOrWhiteSpace($ResumeGuiCompileReceiptPath)
$WorkRoot = Join-Path $RepoRoot ".work"
$PublishedVersionLimit = 3
if ([string]::IsNullOrWhiteSpace($BackupRoot)) {
    $envBackupRoot = [Environment]::GetEnvironmentVariable("AVATAR_RECOVERY_BACKUP_ROOT")
    $BackupRoot = if ([string]::IsNullOrWhiteSpace($envBackupRoot)) {
        Join-Path $WorkRoot "BackupsPrivate"
    } else {
        $envBackupRoot
    }
}
$ReleaseRoot = Join-Path $WorkRoot "Release$($Version.Replace('.', ''))"
$SourcePackageRoot = Join-Path $ReleaseRoot "SourcePackage\$PackageId"
$ProjectRoot = Join-Path $ReleaseRoot "ProjectRoot"
$ProjectPackageRoot = Join-Path $ProjectRoot "Packages\$PackageId"
$CompileProjectRoot = if ([string]::IsNullOrWhiteSpace($UnityCompileProjectRoot)) {
    Join-Path $WorkRoot "UnityCompile$($Version.Replace('.', ''))"
} else {
    [System.IO.Path]::GetFullPath($UnityCompileProjectRoot)
}
$CompileProjectSeedRoot = if ([string]::IsNullOrWhiteSpace($UnityCompileSeedProjectRoot)) {
    Join-Path $WorkRoot "UnityCompile$($PreviousVersion.Replace('.', ''))"
} else {
    [System.IO.Path]::GetFullPath($UnityCompileSeedProjectRoot)
}
$CompileProjectAllowedRoot = if ([string]::IsNullOrWhiteSpace($UnityCompileAllowedRoot)) {
    $WorkRoot
} else {
    [System.IO.Path]::GetFullPath($UnityCompileAllowedRoot)
}
$ProtectionRoot = Join-Path $WorkRoot "Protection$($Version.Replace('.', ''))"
$PrivateBackupRoot = Join-Path $BackupRoot "$Version-protection-private"
$LocalPrivateBackupRoot = Join-Path $WorkRoot "Backups\$Version-protection-private"
$BundledWorkerSdkMinimumVersion = [version]"1.3.0"
$BundledWorkerSdkMaximumVersion = [version]"1.3.4"
try {
    $ParsedReleaseVersion = [version]$Version
}
catch {
    throw "Package version is invalid: $Version"
}
$SupportsBundledWorkerSdk = (
    $ParsedReleaseVersion -ge $BundledWorkerSdkMinimumVersion -and
    $ParsedReleaseVersion -le $BundledWorkerSdkMaximumVersion)
$RequiresHotSwapRemoval = $ParsedReleaseVersion -gt $BundledWorkerSdkMaximumVersion
$AssemblyName = "EditorTools.AvatarRecovery.Editor"
$AssemblyFileName = "$AssemblyName.dll"
$PublicApiAllowlistPath = Join-Path $RepoRoot "Build\PublicApiAllowlist.txt"
$ReflectionSerializationAllowlistPath = Join-Path $RepoRoot "Build\ReflectionSerializationAllowlist.txt"
$BinaryLeakAllowlistPath = Join-Path $RepoRoot "Build\BinaryLeakAllowlist.txt"
$RuntimeIntegrityGuardTargetsPath = Join-Path $RepoRoot "Build\RuntimeIntegrityGuardTargets.txt"
$AntiDebugTargetsPath = Join-Path $RepoRoot "Build\AntiDebugTargets.txt"
$StringEncryptionAllowlistPath = Join-Path $RepoRoot "Build\StringEncryptionAllowlist.txt"
$StringLiteralPolicyPath = Join-Path $RepoRoot "Build\StringLiteralPolicy.json"
$StringLiteralContractModulePath = Join-Path $RepoRoot "Build\StringLiteralContract.psm1"
$TextureArrayPayloadModulePath = Join-Path $RepoRoot "Build\TextureArrayPayload.psm1"
$GuiUnityCompileModulePath = Join-Path $RepoRoot "Build\GuiUnityCompile.psm1"
$ControlFlowObfuscationAllowlistPath = Join-Path $RepoRoot "Build\ControlFlowObfuscationAllowlist.txt"
$AntiDecompileAllowlistPath = Join-Path $RepoRoot "Build\AntiDecompileAllowlist.txt"
$ExpressionMenuNormalizerProjectPath = Join-Path $RepoRoot "Build\ExpressionMenuNormalizer\ExpressionMenuNormalizer.csproj"
$AssetRipperStageScriptPath = Join-Path $RepoRoot "Build\StageBundledAssetRipper.ps1"
$ExpectedAssetRipperZipSha256 = "ff0517cb3bbb0ecde46880726b567ec77623c591e88fce646891aa94df57a68c"
$ExpressionMenuNormalizerTargetFramework = "net48"
$ExpressionMenuNormalizerConfiguration = "Release"
$ExpressionMenuNormalizerStageRoot = Join-Path $SourcePackageRoot "Tools~\ExpressionMenuNormalizer"
$ExpressionMenuNormalizerIntegritySourcePath = Join-Path `
    $SourcePackageRoot `
    "Editor\Core\ExpressionMenuNormalizerPayloadIntegrity.cs"
$ExpressionMenuNormalizerManifestFileName = "SHA256SUMS.txt"
$ExpressionMenuNormalizerAssetsToolsVersion = "3.0.0"
$ExpressionMenuNormalizerAssetsToolsUnsignedSha256 = "d77efbc23e963995a58d8c9f2c4345e86bebc26cfdf8a958aee57583fa77f60d"
$ExpressionMenuNormalizerTextureVersion = "3.0.2"
$ExpressionMenuNormalizerUnsignedRuntimeSha256 = @{
    "AssetRipper.TextureDecoder.dll" = "f4122bf4f3749abfb6b8c98a8ab9440c67544511443ffc06eca0cc423d4228eb"
    "AssetsTools.NET.Texture.dll" = "189d7e51feefb3829e5338790fe60d09cf6e716a7980f7a355a5d78ca003cdca"
    "crunchunity.dll" = "a23f2e66d83551795c941ca36086260a9b3b61d205779faf5f4f949a00393b41"
    "System.Buffers.dll" = "accccfbe45d9f08ffeed9916e37b33e98c65be012cfff6e7fa7b67210ce1fefb"
    "System.Half.dll" = "b1fb190a77169e4a561acfc7883adca479ba43d36f95d85ec36db1b0fa11d0c0"
    "System.Memory.dll" = "bf3fb84664f4097f1a8a9bc71a51dcf8cf1a905d4080a4d290da1730866e856f"
    "System.Numerics.Vectors.dll" = "1d3ef8698281e7cf7371d1554afef5872b39f96c26da772210a33da041ba1183"
    "System.Runtime.CompilerServices.Unsafe.dll" = "66409f670315afe8610f17a4d3a1ee52d72b6a46c544cec97544e8385f90ad74"
}
$ExpressionMenuNormalizerClassPackageSha256 = "e63c5ed98380aa87f8cc4ae408589add2f859f887c232068d9106406cc901e3b"
$ExpressionMenuNormalizerRequiredFileNames = @(
    "ExpressionMenuNormalizer.exe",
    "ExpressionMenuNormalizer.exe.config",
    "AssetRipper.TextureDecoder.dll",
    "AssetsTools.NET.dll",
    "AssetsTools.NET.Texture.dll",
    "crunchunity.dll",
    "System.Buffers.dll",
    "System.Half.dll",
    "System.Memory.dll",
    "System.Numerics.Vectors.dll",
    "System.Runtime.CompilerServices.Unsafe.dll",
    "class.tpk",
    "AssetRipper.TextureDecoder.LICENSE.txt",
    "AssetsTools.NET.LICENSE.txt",
    "Crunch.LICENSE.txt",
    "RuntimeDependencies.LICENSE.txt",
    "THIRD_PARTY_NOTICES.md"
)
$ExpressionMenuNormalizerOptionalFileNames = @()
$ExpressionMenuNormalizerSignedFileNames = @(
    "ExpressionMenuNormalizer.exe",
    "AssetRipper.TextureDecoder.dll",
    "AssetsTools.NET.dll",
    "AssetsTools.NET.Texture.dll",
    "crunchunity.dll",
    "System.Buffers.dll",
    "System.Half.dll",
    "System.Memory.dll",
    "System.Numerics.Vectors.dll",
    "System.Runtime.CompilerServices.Unsafe.dll"
)
$StringHidingProbe = "AVATAR_RECOVERY_STRING_HIDING_TEST_8D1C4C55"
$SelfSignedCertificateSubject = "CN=Nickel-JP AvatarRecovery Self-Signed Code Signing"
$RuntimeIntegrityGuardTypeName = "EditorTools.AvatarRecovery.AvatarRecoveryIntegrityGuard"
$RuntimeIntegrityGuardMethodName = "EnsureTrustedForRuntimeFeature"
$RuntimeIntegritySignatureTypeName = "$RuntimeIntegrityGuardTypeName/RuntimeIntegritySignature"
$RuntimeIntegritySidecarFileName = "$AssemblyFileName.runtime.sig"
$UnityMonoScriptMetadataTypeName = "UnitySourceGeneratedAssemblyMonoScriptTypes_v1"
$UnityMonoScriptMetadataMethodName = "Get"
$StringDecryptorTypeName = "EditorTools.AvatarRecovery.AvatarRecoveryStringDecryptor"
$StringDecryptorMethodName = "D"
$StringEncryptionInlineByteArrayThreshold = 32
$StringEncryptionBlobPrefix = "ARX1:"
$UnityMagicMethods = @(
    "OnGUI",
    "OnEnable",
    "OnDisable",
    "OnDestroy",
    "OnFocus",
    "OnLostFocus",
    "OnHierarchyChange",
    "OnProjectChange",
    "OnSelectionChange",
    "OnInspectorUpdate",
    "CreateGUI",
    "Update",
    "Awake",
    "OnValidate",
    "Reset"
)
$ReflectionPatterns = @(
    "typeof\s*\(",
    "\.GetType\s*\(",
    "Type\.GetType\s*\(",
    "\.GetMethod\s*\(",
    "\.GetProperty\s*\(",
    "\.GetField\s*\(",
    "\.GetEvent\s*\(",
    "\.GetMember\s*\(",
    "\.Invoke\s*\(",
    "Activator\.CreateInstance\s*\(",
    "Assembly\.GetTypes\s*\(",
    "TypeCache\.",
    "FindProperty\s*\(",
    "FindPropertyRelative\s*\(",
    "nameof\s*\(",
    "JsonUtility",
    "XmlSerializer",
    "SerializeField",
    "SerializeReference",
    "FormerlySerializedAs"
)
$AttributeContractPatterns = @(
    "MenuItem",
    "InitializeOnLoad",
    "InitializeOnLoadMethod",
    "CustomEditor",
    "CustomPropertyDrawer",
    "DidReloadScripts",
    "OnOpenAsset",
    "SettingsProvider"
)
$script:CodeSigningMode = "Configured"

# DLL 内の自己検証と Debugger.IsAttached 注入はセキュリティ境界にならず、
# 正規の Unity デバッグを妨げるため恒久的に無効化する。
# 配布物の完全性は Authenticode と外部 .runtime.sig で検証する。
$EnableInProcessRuntimeIntegrityGuard = $false
$EnableAntiDebugInjection = $false
$EnableCecilStringEncryption = $false

function ConvertTo-FullPath {
    param([Parameter(Mandatory = $true)][string]$Path)

    return [System.IO.Path]::GetFullPath($Path)
}

function Assert-UnderPath {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$ParentPath
    )

    $fullPath = ConvertTo-FullPath $Path
    $fullParent = (ConvertTo-FullPath $ParentPath).TrimEnd('\') + '\'
    if (-not $fullPath.StartsWith($fullParent, [StringComparison]::OrdinalIgnoreCase)) {
        throw "安全でないパスです: $fullPath"
    }
}

function Remove-SafeDirectory {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$ParentPath = $WorkRoot
    )

    if (-not (Test-Path $Path)) {
        return
    }

    Assert-UnderPath -Path $Path -ParentPath $ParentPath
    Remove-Item -LiteralPath $Path -Recurse -Force
}

function Ensure-Directory {
    param([Parameter(Mandatory = $true)][string]$Path)

    New-Item -ItemType Directory -Force -Path $Path | Out-Null
}

function Update-SourcePackageFallbackVersion {
    $versionProviderPath = Join-Path `
        $SourcePackageRoot `
        "Editor\Utils\AvatarRecoveryVersionProvider.cs"
    if (-not (Test-Path -LiteralPath $versionProviderPath -PathType Leaf)) {
        throw "AvatarRecoveryVersionProvider source was not found: $versionProviderPath"
    }
    if ([string]::IsNullOrWhiteSpace($Version) -or
        $Version.Contains('"') -or
        $Version.Contains("`r") -or
        $Version.Contains("`n")) {
        throw "Package version cannot be written safely to C# source: $Version"
    }

    $source = Get-Content -LiteralPath $versionProviderPath -Raw -Encoding UTF8
    $pattern = '(?m)^(?<Indent>[ \t]*)internal const string FallbackInstalledVersion = "(?<Current>[^"\r\n]+)";[ \t]*$'
    $matches = [regex]::Matches($source, $pattern)
    if ($matches.Count -ne 1) {
        throw (
            "Expected exactly one FallbackInstalledVersion declaration in " +
            "$versionProviderPath, but found $($matches.Count).")
    }

    $match = $matches[0]
    $replacement = (
        $match.Groups["Indent"].Value +
        'internal const string FallbackInstalledVersion = "' +
        $Version +
        '";')
    $updatedSource = (
        $source.Substring(0, $match.Index) +
        $replacement +
        $source.Substring($match.Index + $match.Length))
    Write-TextUtf8NoBom -Path $versionProviderPath -Value $updatedSource

    $verifiedSource = Get-Content -LiteralPath $versionProviderPath -Raw -Encoding UTF8
    $verifiedMatches = [regex]::Matches($verifiedSource, $pattern)
    if ($verifiedMatches.Count -ne 1 -or
        -not [string]::Equals(
            $verifiedMatches[0].Groups["Current"].Value,
            $Version,
            [StringComparison]::Ordinal)) {
        throw "FallbackInstalledVersion update verification failed: $versionProviderPath"
    }

    Write-Host "Updated FallbackInstalledVersion: $Version"
}

function Initialize-SourcePackage {
    if (-not (Test-Path -LiteralPath $SourcePackageRoot)) {
        $previousSourcePackageRoot = Join-Path $WorkRoot "Release$($PreviousVersion.Replace('.', ''))\SourcePackage\$PackageId"
        if (-not (Test-Path -LiteralPath $previousSourcePackageRoot)) {
            throw "Source package was not found for either current or previous version: $SourcePackageRoot / $previousSourcePackageRoot"
        }

        Ensure-Directory (Split-Path -Parent $SourcePackageRoot)
        Copy-Item -LiteralPath $previousSourcePackageRoot -Destination $SourcePackageRoot -Recurse -Force
    }

    $manifestPath = Join-Path $SourcePackageRoot "package.json"
    if (-not (Test-Path -LiteralPath $manifestPath)) {
        throw "Source package manifest was not found: $manifestPath"
    }

    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    $manifest.version = $Version
    $manifest.url = "$($BaseUrl.TrimEnd('/'))/packages/$PackageId-$Version.zip"
    Write-TextUtf8NoBom -Path $manifestPath -Value (($manifest | ConvertTo-Json -Depth 50) + "`n")
    Update-SourcePackageFallbackVersion

    $packageReadmePath = Join-Path $SourcePackageRoot "README.md"
    if (-not (Test-Path -LiteralPath $packageReadmePath)) {
        throw "Source package README was not found: $packageReadmePath"
    }

    # Windows PowerShell 5.1 は BOM なし UTF-8 を既定 ANSI として読むため明示する。
    $packageReadme = Get-Content -LiteralPath $packageReadmePath -Raw -Encoding UTF8
    $releaseHeading = "## v1.2.1 の主な変更"
    $securityHeading = "## セキュリティモデルと限界"
    $hasReleaseDisclosure = $packageReadme.Contains($releaseHeading)
    $hasSecurityDisclosure = $packageReadme.Contains($securityHeading)
    if ($hasReleaseDisclosure -xor $hasSecurityDisclosure) {
        throw "Source package README contains a partial v1.2.1 security disclosure: $packageReadmePath"
    }

    if (-not $hasReleaseDisclosure) {
        $anchor = "## v1.2.0 の主な変更"
        if (-not $packageReadme.Contains($anchor)) {
            throw "Source package README update anchor was not found: $anchor"
        }

        $securityDisclosure = @"
## v1.2.1 の主な変更

- Unity が生成した元の型名・ソースパス辞書を配布 DLL から削除
- DLL 内自己検証、アンチデバッグ、可逆な ARX1 文字列変換を廃止
- Authenticode、公開チェックサム、外部署名、外部 `.runtime.sig` 検証を配布物の完全性確認として維持

## セキュリティモデルと限界

公開ハッシュ、署名者証明書の thumbprint、外部署名、`.runtime.sig` は、独立して信頼できる経路から期待値を取得した場合に配布物の改変検知へ利用できます。同じ侵害済み配布元から DLL・sidecar・自己署名証明書をまとめて取得しただけでは、信頼の起点にはなりません。

DLL 内の自己検証や `Debugger.IsAttached` 判定は使用しません。同じ DLL と Unity プロセスを制御できる攻撃者は検証コードも同時に変更でき、デバッガ判定は正当な Unity 開発を妨げても静的解析を防げないためです。`.runtime.sig` は外部ツールで検証する配布物です。

マネージド DLL の難読化は、軽いコピーや解析の手間を増やすための速度低下策にすぎません。クライアントへ配布するロジックや鍵の秘匿境界にはならないため、真に秘密である必要がある処理は管理されたサーバー側へ置いてください。

"@
        $packageReadme = $packageReadme.Replace($anchor, "$securityDisclosure$anchor")
        Write-TextUtf8NoBom -Path $packageReadmePath -Value $packageReadme
    }
}

function Write-TextUtf8NoBom {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Value
    )

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $normalizedValue = $Value -replace "`r`n", "`n" -replace "`r", "`n"
    [System.IO.File]::WriteAllText($Path, $normalizedValue, $utf8NoBom)
}

function Read-StringEncryptionKeyBytesFromSource {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "String decryptor source was not found: $Path"
    }

    $source = Get-Content -LiteralPath $Path -Raw
    $match = [regex]::Match($source, '_key\s*=\s*new\s+byte\[\]\s*\{\s*(?<Bytes>[^}]*)\s*\}')
    if (-not $match.Success) {
        throw "String decryptor key literal was not found: $Path"
    }

    $tokens = @([regex]::Matches($match.Groups["Bytes"].Value, '0x[0-9A-Fa-f]{2}|\d+') | ForEach-Object { $_.Value })
    if ($tokens.Count -le 0) {
        throw "String decryptor key literal was empty: $Path"
    }

    $keyBytes = [byte[]]::new($tokens.Count)
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        $token = $tokens[$i]
        $keyBytes[$i] = if ($token.StartsWith("0x", [StringComparison]::OrdinalIgnoreCase)) {
            [Convert]::ToByte($token.Substring(2), 16)
        } else {
            [Convert]::ToByte($token, 10)
        }
    }

    return $keyBytes
}

function Install-ObfuscarIfNeeded {
    if (-not [string]::IsNullOrWhiteSpace($ObfuscarExe)) {
        if (-not (Test-Path $ObfuscarExe)) {
            throw "Obfuscar executable was not found: $ObfuscarExe"
        }
        return (ConvertTo-FullPath $ObfuscarExe)
    }

    $toolPath = Join-Path $WorkRoot "tools\obfuscar"
    $exePath = Join-Path $toolPath "obfuscar.console.exe"
    if (-not (Test-Path $exePath)) {
        Ensure-Directory $toolPath
        & dotnet tool install obfuscar.globaltool --version $ObfuscarToolVersion --tool-path $toolPath
        if ($LASTEXITCODE -ne 0) {
            throw "Obfuscar のインストールに失敗しました。"
        }
    }

    return (ConvertTo-FullPath $exePath)
}

function Resolve-SignTool {
    if (-not [string]::IsNullOrWhiteSpace($SignToolExe)) {
        if (-not (Test-Path $SignToolExe)) {
            throw "SignTool executable was not found: $SignToolExe"
        }
        return (ConvertTo-FullPath $SignToolExe)
    }

    $candidatePatterns = @(
        (Join-Path ${env:ProgramFiles(x86)} "Windows Kits\10\bin\*\x64\signtool.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "Windows Kits\10\App Certification Kit\signtool.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "Microsoft SDKs\ClickOnce\SignTool\signtool.exe")
    )

    foreach ($pattern in $candidatePatterns) {
        $candidate = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending |
            Select-Object -First 1
        if ($null -ne $candidate) {
            return (ConvertTo-FullPath $candidate.FullName)
        }
    }

    throw "SignTool executable was not found. Install Windows SDK or pass -SignToolExe."
}

function Get-CodeSigningPassword {
    if ([string]::IsNullOrWhiteSpace($CodeSigningCertificatePasswordEnv)) {
        return ""
    }

    $password = [Environment]::GetEnvironmentVariable($CodeSigningCertificatePasswordEnv)
    if ($null -eq $password) {
        return ""
    }

    return $password
}

function Assert-CertificatePathIsPrivate {
    param([Parameter(Mandatory = $true)][string]$Path)

    $fullPath = ConvertTo-FullPath $Path
    $repoRoot = (ConvertTo-FullPath $RepoRoot).TrimEnd('\') + '\'
    $privateRoot = (ConvertTo-FullPath (Join-Path $WorkRoot "BackupsPrivate")).TrimEnd('\') + '\'
    if ($fullPath.StartsWith($repoRoot, [StringComparison]::OrdinalIgnoreCase) -and
        -not $fullPath.StartsWith($privateRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Code signing certificate must not be stored in the public repository tree: $fullPath"
    }
}

function Test-CertificateHasCodeSigningUsage {
    param([Parameter(Mandatory = $true)][System.Security.Cryptography.X509Certificates.X509Certificate2]$Certificate)

    foreach ($extension in $Certificate.Extensions) {
        if ($extension.Oid.Value -ne "2.5.29.37") {
            continue
        }

        $eku = [System.Security.Cryptography.X509Certificates.X509EnhancedKeyUsageExtension]$extension
        foreach ($usage in $eku.EnhancedKeyUsages) {
            if ($usage.Value -eq "1.3.6.1.5.5.7.3.3") {
                return $true
            }
        }

        return $false
    }

    return $true
}

function Get-PublicCertificatePath {
    $certificateDir = Join-Path $RepoRoot "certificates"
    Ensure-Directory $certificateDir
    return (Join-Path $certificateDir "avatar-recovery-self-signed-code-signing.cer")
}

function Get-PublicCertificatePemPath {
    $certificateDir = Join-Path $RepoRoot "certificates"
    Ensure-Directory $certificateDir
    return (Join-Path $certificateDir "avatar-recovery-self-signed-code-signing.cer.pem")
}

function Write-CertificatePem {
    param(
        [Parameter(Mandatory = $true)][System.Security.Cryptography.X509Certificates.X509Certificate2]$Certificate,
        [Parameter(Mandatory = $true)][string]$Path
    )

    $base64 = [Convert]::ToBase64String($Certificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Cert))
    $builder = [System.Text.StringBuilder]::new()
    [void]$builder.AppendLine("-----BEGIN CERTIFICATE-----")
    for ($index = 0; $index -lt $base64.Length; $index += 64) {
        $length = [Math]::Min(64, $base64.Length - $index)
        [void]$builder.AppendLine($base64.Substring($index, $length))
    }
    [void]$builder.AppendLine("-----END CERTIFICATE-----")

    Write-TextUtf8NoBom -Path $Path -Value $builder.ToString()
}

function Get-ExistingSelfSignedCodeSigningCertificate {
    $minimumExpiry = (Get-Date).AddMonths(3)
    Get-ChildItem -Path "Cert:\CurrentUser\My" -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Subject -eq $SelfSignedCertificateSubject -and
            $_.HasPrivateKey -and
            $_.NotAfter -gt $minimumExpiry -and
            (Test-CertificateHasCodeSigningUsage -Certificate $_)
        } |
        Sort-Object NotAfter -Descending |
        Select-Object -First 1
}

function Import-PublicCertificateIfMissing {
    param(
        [Parameter(Mandatory = $true)][string]$CertificatePath,
        [Parameter(Mandatory = $true)][string]$StoreName,
        [Parameter(Mandatory = $true)][string]$Thumbprint
    )

    $storePath = "Cert:\CurrentUser\$StoreName"
    $existing = Get-ChildItem -Path $storePath -ErrorAction SilentlyContinue |
        Where-Object { ($_.Thumbprint -replace '\s', '').ToUpperInvariant() -eq $Thumbprint } |
        Select-Object -First 1
    if ($null -ne $existing) {
        return
    }

    Import-Certificate -FilePath $CertificatePath -CertStoreLocation $storePath | Out-Null
}

function Ensure-SelfSignedCodeSigningCertificate {
    $certificate = Get-ExistingSelfSignedCodeSigningCertificate
    if ($null -eq $certificate) {
        Write-Host "Creating AvatarRecovery self-signed code signing certificate."
        $certificate = New-SelfSignedCertificate `
            -Type CodeSigningCert `
            -Subject $SelfSignedCertificateSubject `
            -CertStoreLocation "Cert:\CurrentUser\My" `
            -KeyAlgorithm RSA `
            -KeyLength 3072 `
            -HashAlgorithm SHA256 `
            -KeyExportPolicy NonExportable `
            -NotAfter (Get-Date).AddYears(5)
    }

    if ($null -eq $certificate -or -not $certificate.HasPrivateKey) {
        throw "Self-signed code signing certificate could not be created."
    }

    $thumbprint = ($certificate.Thumbprint -replace '\s', '').ToUpperInvariant()
    $publicCertificatePath = Get-PublicCertificatePath
    Export-Certificate -Cert $certificate -FilePath $publicCertificatePath -Force | Out-Null
    Write-CertificatePem -Certificate $certificate -Path (Get-PublicCertificatePemPath)

    if ($TrustSelfSignedCertificateForAuthenticode) {
        # 明示指定された場合だけ CurrentUser の信頼ストアへ登録する。
        Import-PublicCertificateIfMissing -CertificatePath $publicCertificatePath -StoreName "Root" -Thumbprint $thumbprint
        Import-PublicCertificateIfMissing -CertificatePath $publicCertificatePath -StoreName "TrustedPublisher" -Thumbprint $thumbprint
    }

    $script:CodeSigningMode = "SelfSigned"
    return $thumbprint
}

function Get-ConfiguredCertificateThumbprint {
    if (-not [string]::IsNullOrWhiteSpace($CodeSigningCertificateThumbprint)) {
        $script:CodeSigningMode = "CertificateStore"
        $thumbprint = ($CodeSigningCertificateThumbprint -replace '\s', '').ToUpperInvariant()
        $certPath = "Cert:\$CodeSigningCertificateStoreLocation\$CodeSigningCertificateStoreName\$thumbprint"
        $cert = Get-Item -LiteralPath $certPath -ErrorAction SilentlyContinue
        if ($null -eq $cert) {
            throw "Code signing certificate was not found in ${CodeSigningCertificateStoreLocation}\${CodeSigningCertificateStoreName}: $thumbprint"
        }
        if (-not $cert.HasPrivateKey) {
            throw "Code signing certificate does not have a private key: $thumbprint"
        }
        if (-not (Test-CertificateHasCodeSigningUsage -Certificate $cert)) {
            throw "Certificate is not valid for code signing: $thumbprint"
        }

        return $thumbprint
    }

    if (-not [string]::IsNullOrWhiteSpace($CodeSigningCertificatePath)) {
        $script:CodeSigningMode = "CertificateFile"
        if (-not (Test-Path $CodeSigningCertificatePath)) {
            throw "Code signing certificate file was not found: $CodeSigningCertificatePath"
        }

        Assert-CertificatePathIsPrivate -Path $CodeSigningCertificatePath
        $password = Get-CodeSigningPassword
        try {
            $cert = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new(
                (ConvertTo-FullPath $CodeSigningCertificatePath),
                $password)
        }
        catch {
            throw "Code signing certificate file could not be opened. Check $CodeSigningCertificatePasswordEnv."
        }

        if (-not $cert.HasPrivateKey) {
            throw "Code signing certificate file does not include a private key."
        }
        if (-not (Test-CertificateHasCodeSigningUsage -Certificate $cert)) {
            throw "Certificate is not valid for code signing."
        }

        $thumbprint = ($cert.Thumbprint -replace '\s', '').ToUpperInvariant()
        $storePath = "Cert:\$CodeSigningCertificateStoreLocation\$CodeSigningCertificateStoreName"
        try {
            $securePassword = if ([string]::IsNullOrEmpty($password)) {
                $null
            } else {
                ConvertTo-SecureString -String $password -AsPlainText -Force
            }

            if ($null -eq $securePassword) {
                Import-PfxCertificate `
                    -FilePath (ConvertTo-FullPath $CodeSigningCertificatePath) `
                    -CertStoreLocation $storePath | Out-Null
            }
            else {
                Import-PfxCertificate `
                    -FilePath (ConvertTo-FullPath $CodeSigningCertificatePath) `
                    -CertStoreLocation $storePath `
                    -Password $securePassword | Out-Null
            }

            $imported = Get-Item -LiteralPath (Join-Path $storePath $thumbprint) -ErrorAction SilentlyContinue
            if ($null -ne $imported -and $imported.HasPrivateKey) {
                $script:CodeSigningMode = "CertificateStore"
            }
        }
        catch {
            Write-Warning "PFX certificate could not be imported into the certificate store. Falling back to signtool /f mode: $($_.Exception.Message)"
            $script:CodeSigningMode = "CertificateFile"
        }

        return $thumbprint
    }

    if ([string]::IsNullOrWhiteSpace($CodeSigningCertificateThumbprint)) {
        if (-not $DisableSelfSignedCertificate) {
            return (Ensure-SelfSignedCodeSigningCertificate)
        }

        throw "Code signing is required. Set -CodeSigningCertificateThumbprint or -CodeSigningCertificatePath, or set AVATAR_RECOVERY_CODE_SIGNING_THUMBPRINT / AVATAR_RECOVERY_CODE_SIGNING_CERT_PATH."
    }
}

function Get-CodeSigningContext {
    if ($AllowUnsignedPackage) {
        Write-Warning "Unsigned package build is explicitly allowed. Do not publish this build."
        return [PSCustomObject]@{
            Required = $false
            SignTool = ""
            ExpectedThumbprint = ""
            Mode = "Unsigned"
        }
    }

    $signTool = Resolve-SignTool
    $expectedThumbprint = Get-ConfiguredCertificateThumbprint

    return [PSCustomObject]@{
        Required = $true
        SignTool = $signTool
        ExpectedThumbprint = $expectedThumbprint
        Mode = $script:CodeSigningMode
        UseStore = ($script:CodeSigningMode -ne "CertificateFile")
    }
}

function Invoke-CodeSign {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)]$Context
    )

    if (-not $Context.Required) {
        return
    }

    if ($SigningMode -eq "SignPath") {
        foreach ($requiredValue in @(
            @{ Name = "SignPathOrganizationId"; Value = $SignPathOrganizationId },
            @{ Name = "SignPathProjectSlug"; Value = $SignPathProjectSlug },
            @{ Name = "SignPathSigningPolicySlug"; Value = $SignPathSigningPolicySlug },
            @{ Name = "SignPathApiToken"; Value = $SignPathApiToken }
        )) {
            if ([string]::IsNullOrWhiteSpace($requiredValue.Value)) {
                throw "SignPath signing requires -$($requiredValue.Name) or the matching SIGNPATH_* environment variable."
            }
        }

        $command = Get-Command -Name Submit-SigningRequest -ErrorAction SilentlyContinue
        if ($null -eq $command) {
            throw "SignPath PowerShell command Submit-SigningRequest was not found. Install and import the SignPath module before using -SigningMode SignPath."
        }

        Submit-SigningRequest `
            -OrganizationId $SignPathOrganizationId `
            -ProjectSlug $SignPathProjectSlug `
            -SigningPolicySlug $SignPathSigningPolicySlug `
            -ApiToken $SignPathApiToken `
            -InputArtifactPath (ConvertTo-FullPath $Path) `
            -OutputArtifactPath (ConvertTo-FullPath $Path) `
            -WaitForCompletion
        return
    }

    $arguments = New-Object System.Collections.Generic.List[string]
    [void]$arguments.Add("sign")
    [void]$arguments.Add("/fd")
    [void]$arguments.Add("SHA256")
    [void]$arguments.Add("/v")

    if (-not [string]::IsNullOrWhiteSpace($TimestampUrl)) {
        [void]$arguments.Add("/tr")
        [void]$arguments.Add($TimestampUrl)
        [void]$arguments.Add("/td")
        [void]$arguments.Add("SHA256")
    }

    if ($Context.UseStore) {
        [void]$arguments.Add("/s")
        [void]$arguments.Add($CodeSigningCertificateStoreName)
        if ($CodeSigningCertificateStoreLocation -eq "LocalMachine") {
            [void]$arguments.Add("/sm")
        }
        [void]$arguments.Add("/sha1")
        [void]$arguments.Add($Context.ExpectedThumbprint)
    }
    elseif (-not [string]::IsNullOrWhiteSpace($CodeSigningCertificatePath)) {
        [void]$arguments.Add("/f")
        [void]$arguments.Add((ConvertTo-FullPath $CodeSigningCertificatePath))
        $password = Get-CodeSigningPassword
        if (-not [string]::IsNullOrEmpty($password)) {
            [void]$arguments.Add("/p")
            [void]$arguments.Add($password)
        }
    }
    else {
        [void]$arguments.Add("/s")
        [void]$arguments.Add($CodeSigningCertificateStoreName)
        if ($CodeSigningCertificateStoreLocation -eq "LocalMachine") {
            [void]$arguments.Add("/sm")
        }
        [void]$arguments.Add("/sha1")
        [void]$arguments.Add($Context.ExpectedThumbprint)
    }

    [void]$arguments.Add((ConvertTo-FullPath $Path))

    & $Context.SignTool @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Authenticode signing failed for: $Path"
    }
}

function Test-CodeSignature {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)]$Context
    )

    if (-not $Context.Required) {
        return
    }

    $signature = Get-AuthenticodeSignature -LiteralPath $Path
    if ($signature.Status -eq "NotSigned" -or $signature.Status -eq "HashMismatch" -or $signature.Status -eq "NotSupportedFileFormat") {
        throw "Authenticode signature is broken for ${Path}: $($signature.Status) $($signature.StatusMessage)"
    }

    if ($null -eq $signature.SignerCertificate) {
        throw "Authenticode signer certificate was not found for: $Path"
    }

    $actualThumbprint = ($signature.SignerCertificate.Thumbprint -replace '\s', '').ToUpperInvariant()
    $expectedAuthenticodeThumbprint = if ($SigningMode -eq "SignPath" -and -not [string]::IsNullOrWhiteSpace($SignPathExpectedCertificateThumbprint)) {
        ($SignPathExpectedCertificateThumbprint -replace '\s', '').ToUpperInvariant()
    } else {
        $Context.ExpectedThumbprint
    }
    if (-not [string]::IsNullOrWhiteSpace($expectedAuthenticodeThumbprint) -and $actualThumbprint -ne $expectedAuthenticodeThumbprint) {
        throw "Unexpected signer certificate for ${Path}: $actualThumbprint"
    }

    if ($SigningMode -eq "SignPath" -and $signature.Status -ne "Valid") {
        throw "SignPath certificate requires a full trust chain for ${Path}: $($signature.Status) $($signature.StatusMessage)"
    }

    if ($signature.Status -ne "Valid") {
        Write-Warning "Authenticode trust chain is not Valid for ${Path}: $($signature.Status). The signer thumbprint was verified instead."
    }
}

function Save-CodeSignatureReport {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$ReportName,
        [Parameter(Mandatory = $true)]$Context
    )

    if (-not $Context.Required) {
        return
    }

    $signature = Get-AuthenticodeSignature -LiteralPath $Path
    $report = [PSCustomObject]@{
        Path = ConvertTo-FullPath $Path
        Status = [string]$signature.Status
        StatusMessage = $signature.StatusMessage
        SigningMode = $Context.Mode
        SignerSubject = if ($signature.SignerCertificate) { $signature.SignerCertificate.Subject } else { "" }
        SignerThumbprint = if ($signature.SignerCertificate) { $signature.SignerCertificate.Thumbprint } else { "" }
        TimeStamperSubject = if ($signature.TimeStamperCertificate) { $signature.TimeStamperCertificate.Subject } else { "" }
        TimeStamperThumbprint = if ($signature.TimeStamperCertificate) { $signature.TimeStamperCertificate.Thumbprint } else { "" }
    }

    $reportPath = Join-Path $PrivateBackupRoot $ReportName
    $report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $reportPath -Encoding UTF8
    Copy-Item -LiteralPath $reportPath -Destination $LocalPrivateBackupRoot -Force
}

function Get-CodeSigningCertificateFromContext {
    param([Parameter(Mandatory = $true)]$Context)

    if (-not $Context.Required) {
        return $null
    }

    if ($Context.Mode -eq "CertificateFile") {
        $password = Get-CodeSigningPassword
        return [System.Security.Cryptography.X509Certificates.X509Certificate2]::new(
            (ConvertTo-FullPath $CodeSigningCertificatePath),
            $password)
    }

    $thumbprint = ($Context.ExpectedThumbprint -replace '\s', '').ToUpperInvariant()
    $certPath = "Cert:\$CodeSigningCertificateStoreLocation\$CodeSigningCertificateStoreName\$thumbprint"
    $certificate = Get-Item -LiteralPath $certPath -ErrorAction SilentlyContinue
    if ($null -eq $certificate) {
        throw "Code signing certificate was not found for detached signatures: $thumbprint"
    }

    return $certificate
}

function Test-DetachedSignatureFile {
    param(
        [Parameter(Mandatory = $true)][string]$TargetPath,
        [Parameter(Mandatory = $true)][string]$SignaturePath,
        [Parameter(Mandatory = $true)][string]$CertificatePath
    )

    if (-not (Test-Path -LiteralPath $TargetPath)) {
        throw "Detached signature target was not found: $TargetPath"
    }
    if (-not (Test-Path -LiteralPath $SignaturePath)) {
        throw "Detached signature file was not found: $SignaturePath"
    }
    if (-not (Test-Path -LiteralPath $CertificatePath)) {
        throw "Detached signature certificate was not found: $CertificatePath"
    }

    $signature = Get-Content -LiteralPath $SignaturePath -Raw | ConvertFrom-Json
    if ($signature.format -ne "AvatarRecovery detached signature v1") {
        throw "Unsupported detached signature format: $SignaturePath"
    }
    if ($signature.algorithm -ne "RSA-SHA256-PKCS1") {
        throw "Unsupported detached signature algorithm: $SignaturePath"
    }

    $actualHash = (Get-FileHash -LiteralPath $TargetPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne $signature.targetSha256) {
        throw "Detached signature target hash mismatch: $TargetPath"
    }

    $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new((ConvertTo-FullPath $CertificatePath))
    try {
        $actualThumbprint = ($certificate.Thumbprint -replace '\s', '').ToUpperInvariant()
        if ($actualThumbprint -ne (($signature.signerThumbprint -replace '\s', '').ToUpperInvariant())) {
            throw "Detached signature certificate mismatch: $SignaturePath"
        }

        $publicKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($certificate)
        if ($null -eq $publicKey) {
            throw "Detached signature public key was not available: $CertificatePath"
        }
        try {
            $targetBytes = [System.IO.File]::ReadAllBytes((ConvertTo-FullPath $TargetPath))
            $signatureBytes = [Convert]::FromBase64String($signature.signatureBase64)
            $verified = $publicKey.VerifyData(
                $targetBytes,
                $signatureBytes,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
            if (-not $verified) {
                throw "Detached signature verification failed: $SignaturePath"
            }
        }
        finally {
            $publicKey.Dispose()
        }
    }
    finally {
        $certificate.Dispose()
    }
}

function Write-DetachedSignatureFile {
    param(
        [Parameter(Mandatory = $true)][string]$TargetPath,
        [Parameter(Mandatory = $true)][string]$SignaturePath,
        [Parameter(Mandatory = $true)][string]$TargetRelativePath,
        [Parameter(Mandatory = $true)]$Context
    )

    if (-not $Context.Required) {
        return
    }

    $certificate = Get-CodeSigningCertificateFromContext -Context $Context
    if ($null -eq $certificate -or -not $certificate.HasPrivateKey) {
        throw "Detached signature certificate does not have a private key."
    }

    $publicCertificatePath = Get-PublicCertificatePath
    try {
        Export-Certificate -Cert $certificate -FilePath $publicCertificatePath -Force | Out-Null
        Write-CertificatePem -Certificate $certificate -Path (Get-PublicCertificatePemPath)

        $privateKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($certificate)
        if ($null -eq $privateKey) {
            throw "Detached signature private key was not available."
        }
        try {
            $targetBytes = [System.IO.File]::ReadAllBytes((ConvertTo-FullPath $TargetPath))
            $signatureBytes = $privateKey.SignData(
                $targetBytes,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
        }
        finally {
            $privateKey.Dispose()
        }
        $targetHash = (Get-FileHash -LiteralPath $TargetPath -Algorithm SHA256).Hash.ToLowerInvariant()

        $signature = [ordered]@{
            format = "AvatarRecovery detached signature v1"
            algorithm = "RSA-SHA256-PKCS1"
            signedAtUtc = [DateTime]::UtcNow.ToString("o")
            target = $TargetRelativePath
            targetSha256 = $targetHash
            signerCertificate = "certificates/avatar-recovery-self-signed-code-signing.cer"
            signerCertificatePem = "certificates/avatar-recovery-self-signed-code-signing.cer.pem"
            signerThumbprint = (($certificate.Thumbprint -replace '\s', '').ToUpperInvariant())
            signatureBase64 = [Convert]::ToBase64String($signatureBytes)
        }

        Write-TextUtf8NoBom -Path $SignaturePath -Value (($signature | ConvertTo-Json -Depth 10) + [Environment]::NewLine)
    }
    finally {
        $certificate.Dispose()
    }
    Test-DetachedSignatureFile -TargetPath $TargetPath -SignaturePath $SignaturePath -CertificatePath $publicCertificatePath
    Write-Host "Created detached signature: $SignaturePath"
}

function Write-PublicDetachedSignatures {
    param(
        [Parameter(Mandatory = $true)][string]$ZipPath,
        [Parameter(Mandatory = $true)][string]$ChecksumPath,
        [Parameter(Mandatory = $true)][string]$IndexPath,
        [Parameter(Mandatory = $true)]$Context
    )

    if (-not $Context.Required) {
        return
    }

    if ($Version -eq '2.0.10') {
        $moduleRelativePath = "packages/$PackageId.world-events-$Version.tgz"
        $modulePath = Join-Path $RepoRoot $moduleRelativePath
        Write-DetachedSignatureFile -TargetPath $modulePath -SignaturePath "$modulePath.sig" -TargetRelativePath $moduleRelativePath -Context $Context
    }

    Write-DetachedSignatureFile `
        -TargetPath $ZipPath `
        -SignaturePath "$ZipPath.sig" `
        -TargetRelativePath "packages/$PackageId-$Version.zip" `
        -Context $Context

    Write-DetachedSignatureFile `
        -TargetPath $ChecksumPath `
        -SignaturePath "$ChecksumPath.sig" `
        -TargetRelativePath "checksums/$PackageId-$Version.sha256.txt" `
        -Context $Context

    Write-DetachedSignatureFile `
        -TargetPath $IndexPath `
        -SignaturePath "$IndexPath.sig" `
        -TargetRelativePath "index.json" `
        -Context $Context
}

function Write-PublicChecksumManifest {
    param(
        [Parameter(Mandatory = $true)][string]$ZipPath,
        [Parameter(Mandatory = $true)][string]$DllPath,
        [AllowNull()][string]$RuntimeIntegritySidecarPath = "",
        [Parameter(Mandatory = $true)]$Context
    )

    $checksumsDir = Join-Path $RepoRoot "checksums"
    Ensure-Directory $checksumsDir
    $manifestPath = Join-Path $checksumsDir "$PackageId-$Version.sha256.txt"

    $zipRelativePath = "packages/$PackageId-$Version.zip"
    $dllRelativePath = "packages/$PackageId-$Version.zip!/Editor/$AssemblyFileName"
    $zipHash = (Get-FileHash -LiteralPath $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $dllHash = (Get-FileHash -LiteralPath $DllPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $signature = Get-AuthenticodeSignature -LiteralPath $DllPath

    $lines = New-Object System.Collections.Generic.List[string]
    [void]$lines.Add("# AvatarRecovery $Version public checksums")
    [void]$lines.Add("# GeneratedAtUtc: $([DateTime]::UtcNow.ToString("o"))")
    [void]$lines.Add("# PackageId: $PackageId")
    [void]$lines.Add("# SigningMode: $($Context.Mode)")
    [void]$lines.Add("# SignerSubject: $($signature.SignerCertificate.Subject)")
    [void]$lines.Add("# SignerThumbprint: $(($signature.SignerCertificate.Thumbprint -replace '\s', '').ToUpperInvariant())")
    [void]$lines.Add("# SignatureStatus: $($signature.Status)")

    if ($Context.Required) {
        $certificate = Get-CodeSigningCertificateFromContext -Context $Context
        $publicCertificatePath = Get-PublicCertificatePath
        Export-Certificate -Cert $certificate -FilePath $publicCertificatePath -Force | Out-Null
        Write-CertificatePem -Certificate $certificate -Path (Get-PublicCertificatePemPath)
        $certificateRelativePath = "certificates/avatar-recovery-self-signed-code-signing.cer"
        $certificateHash = (Get-FileHash -LiteralPath $publicCertificatePath -Algorithm SHA256).Hash.ToLowerInvariant()
        [void]$lines.Add("$certificateHash  $certificateRelativePath")

        $publicCertificatePemPath = Get-PublicCertificatePemPath
        if (Test-Path -LiteralPath $publicCertificatePemPath) {
            $certificatePemRelativePath = "certificates/avatar-recovery-self-signed-code-signing.cer.pem"
            $certificatePemHash = (Get-FileHash -LiteralPath $publicCertificatePemPath -Algorithm SHA256).Hash.ToLowerInvariant()
            [void]$lines.Add("$certificatePemHash  $certificatePemRelativePath")
        }
    }

    [void]$lines.Add("$zipHash  $zipRelativePath")
    [void]$lines.Add("$dllHash  $dllRelativePath")
    if (-not [string]::IsNullOrWhiteSpace($RuntimeIntegritySidecarPath) -and
        (Test-Path -LiteralPath $RuntimeIntegritySidecarPath)) {
        $sidecarHash = (Get-FileHash -LiteralPath $RuntimeIntegritySidecarPath -Algorithm SHA256).Hash.ToLowerInvariant()
        [void]$lines.Add("$sidecarHash  packages/$PackageId-$Version.zip!/Editor/$RuntimeIntegritySidecarFileName")
    }

    # 別添も本体の署名付きチェックサムに含める。
    if ($Version -eq '2.0.10') {
        $moduleRelativePath = "packages/$PackageId.world-events-$Version.tgz"
        $modulePath = Join-Path $RepoRoot $moduleRelativePath
        $moduleHash = (Get-FileHash -LiteralPath $modulePath -Algorithm SHA256).Hash.ToLowerInvariant()
        [void]$lines.Add("$moduleHash  $moduleRelativePath")
    }
    Write-TextUtf8NoBom -Path $manifestPath -Value (($lines -join "`n") + "`n")
    Write-Host "Created public checksum manifest: $manifestPath"
}

function Get-CSharpBoolLiteral {
    param([bool]$Value)

    if ($Value) {
        return "true"
    }

    return "false"
}

function Ensure-RuntimeIntegrityGuardSource {
    param([Parameter(Mandatory = $true)]$Context)

    $utilsDir = Join-Path $SourcePackageRoot "Editor\Utils"
    Ensure-Directory $utilsDir

    $sourcePath = Join-Path $utilsDir "AvatarRecoveryIntegrityGuard.cs"
    if (-not $EnableInProcessRuntimeIntegrityGuard) {
        $removedLegacySource = Test-Path -LiteralPath $sourcePath
        if ($removedLegacySource) {
            Remove-Item -LiteralPath $sourcePath -Force
        }

        return [PSCustomObject]@{
            Enabled = $false
            SourcePath = ConvertTo-FullPath $sourcePath
            RemovedLegacySource = $removedLegacySource
            Reason = "ExternalSidecarOnly"
        }
    }

    $required = -not $DisableRuntimeIntegrityGuard -and $Context.Required
    $expectedThumbprint = if ($required) { ($Context.ExpectedThumbprint -replace '\s', '').ToUpperInvariant() } else { "" }
    $requiredLiteral = Get-CSharpBoolLiteral -Value $required

    $source = @"
using System;
using System.IO;
using System.Reflection;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

using UnityEditor;
using UnityEngine;

namespace EditorTools.AvatarRecovery
{
    [InitializeOnLoad]
    internal static class AvatarRecoveryIntegrityGuard
    {
        private const bool RuntimeIntegrityRequired = $requiredLiteral;
        private const string SidecarFileName = "$RuntimeIntegritySidecarFileName";
        private const string ExpectedSignerThumbprint = "$expectedThumbprint";
        private const string ExpectedFormat = "AvatarRecovery runtime integrity signature v1";
        private const string ExpectedAlgorithm = "RSA-SHA256-PKCS1";

        private static bool _verified;
        private static bool _trusted;
        private static string _failureReason = string.Empty;

        static AvatarRecoveryIntegrityGuard()
        {
            RefreshTrustCache();
        }

        internal static bool IsTrusted
        {
            get
            {
                RefreshTrustCache();
                return _trusted;
            }
        }

        internal static string FailureReason
        {
            get
            {
                RefreshTrustCache();
                return _failureReason ?? string.Empty;
            }
        }

        internal static void EnsureTrustedForRuntimeFeature()
        {
            RefreshTrustCache();
            if (_trusted) return;

            throw new InvalidOperationException(
                "[AvatarRecovery] Runtime integrity check failed: " +
                (string.IsNullOrEmpty(_failureReason) ? "unknown" : _failureReason));
        }

        private static void RefreshTrustCache()
        {
            if (_verified) return;
            _verified = true;

            if (!RuntimeIntegrityRequired)
            {
                _trusted = true;
                _failureReason = string.Empty;
                return;
            }

            try
            {
                var assemblyPath = Assembly.GetExecutingAssembly().Location;
                if (string.IsNullOrEmpty(assemblyPath) || !File.Exists(assemblyPath))
                {
                    Fail("assembly path was not available");
                    return;
                }

                var directory = Path.GetDirectoryName(assemblyPath) ?? string.Empty;
                var sidecarPath = Path.Combine(directory, SidecarFileName);
                if (!File.Exists(sidecarPath))
                {
                    Fail("runtime integrity sidecar was not found");
                    return;
                }

                var sidecarText = File.ReadAllText(sidecarPath);
                var sidecar = JsonUtility.FromJson<RuntimeIntegritySignature>(sidecarText);
                if (sidecar == null)
                {
                    Fail("runtime integrity sidecar could not be parsed");
                    return;
                }

                if (!string.Equals(sidecar.format, ExpectedFormat, StringComparison.Ordinal))
                {
                    Fail("runtime integrity sidecar format mismatch");
                    return;
                }

                if (!string.Equals(sidecar.algorithm, ExpectedAlgorithm, StringComparison.Ordinal))
                {
                    Fail("runtime integrity sidecar algorithm mismatch");
                    return;
                }

                var assemblyBytes = File.ReadAllBytes(assemblyPath);
                var actualHash = ComputeSha256Hex(assemblyBytes);
                if (!string.Equals(actualHash, sidecar.targetSha256, StringComparison.OrdinalIgnoreCase))
                {
                    Fail("assembly SHA-256 mismatch");
                    return;
                }

                var certificateBytes = Convert.FromBase64String(sidecar.signerCertificateBase64);
                using (var certificate = new X509Certificate2(certificateBytes))
                {
                    var actualThumbprint = NormalizeThumbprint(certificate.Thumbprint);
                    if (!string.Equals(actualThumbprint, ExpectedSignerThumbprint, StringComparison.OrdinalIgnoreCase))
                    {
                        Fail("signer certificate thumbprint mismatch");
                        return;
                    }

                    var signatureBytes = Convert.FromBase64String(sidecar.signatureBase64);
                    using (var publicKey = certificate.GetRSAPublicKey())
                    {
                        if (publicKey == null ||
                            !publicKey.VerifyData(
                                assemblyBytes,
                                signatureBytes,
                                HashAlgorithmName.SHA256,
                                RSASignaturePadding.Pkcs1))
                        {
                            Fail("runtime integrity signature verification failed");
                            return;
                        }
                    }
                }

                _trusted = true;
                _failureReason = string.Empty;
            }
            catch (Exception ex)
            {
                Fail("Exception: " + ex.Message);
            }
        }

        private static string ComputeSha256Hex(byte[] bytes)
        {
            using (var sha256 = SHA256.Create())
            {
                var hash = sha256.ComputeHash(bytes);
                var chars = new char[hash.Length * 2];
                for (int i = 0; i < hash.Length; i++)
                {
                    var b = hash[i];
                    chars[i * 2] = GetHexChar(b >> 4);
                    chars[i * 2 + 1] = GetHexChar(b & 0x0F);
                }

                return new string(chars);
            }
        }

        private static char GetHexChar(int value)
        {
            return (char)(value < 10 ? '0' + value : 'a' + value - 10);
        }

        private static string NormalizeThumbprint(string thumbprint)
        {
            return string.IsNullOrEmpty(thumbprint)
                ? string.Empty
                : thumbprint.Replace(" ", string.Empty).ToUpperInvariant();
        }

        private static void Fail(string reason)
        {
            _trusted = false;
            _failureReason = reason ?? string.Empty;
            Debug.LogError("[AvatarRecovery] Runtime integrity check failed: " + _failureReason);
        }

        [Serializable]
        private sealed class RuntimeIntegritySignature
        {
            public string format;
            public string algorithm;
            public string target;
            public string targetSha256;
            public string signerThumbprint;
            public string signerCertificateBase64;
            public string signatureBase64;
        }
    }
}
"@

    Write-TextUtf8NoBom -Path $sourcePath -Value $source
    return [PSCustomObject]@{
        Enabled = $required
        SourcePath = ConvertTo-FullPath $sourcePath
        ExpectedThumbprint = $expectedThumbprint
        SidecarFileName = $RuntimeIntegritySidecarFileName
    }
}

function Ensure-StringDecryptorSource {
    $utilsDir = Join-Path $SourcePackageRoot "Editor\Utils"
    Ensure-Directory $utilsDir

    $sourcePath = Join-Path $utilsDir "AvatarRecoveryStringDecryptor.cs"
    if (-not $EnableCecilStringEncryption -or $DisableCecilStringEncryption) {
        if (Test-Path -LiteralPath $sourcePath) {
            Remove-Item -LiteralPath $sourcePath -Force
        }
        $script:StringEncryptionKeyBytes = $null
        return [PSCustomObject]@{
            Enabled = $false
            SourcePath = ConvertTo-FullPath $sourcePath
            KeyLength = 0
            Reason = if (-not $EnableCecilStringEncryption) { "RetiredIneffectiveLocalEncryption" } else { "DisabledBySwitch" }
        }
    }

    if ($SkipUnityCompile) {
        $compiledSourcePath = Join-Path $CompileProjectRoot "Packages\$PackageId\Editor\Utils\AvatarRecoveryStringDecryptor.cs"
        if (-not (Test-Path -LiteralPath $compiledSourcePath)) {
            throw "SkipUnityCompile with Cecil string encryption requires an existing compiled string decryptor source. Rebuild without -SkipUnityCompile or use -DisableCecilStringEncryption."
        }

        $keyBytes = Read-StringEncryptionKeyBytesFromSource -Path $compiledSourcePath
        $script:StringEncryptionKeyBytes = $keyBytes
        Copy-Item -LiteralPath $compiledSourcePath -Destination $sourcePath -Force
        return [PSCustomObject]@{
            Enabled = $true
            SourcePath = ConvertTo-FullPath $sourcePath
            KeyLength = $keyBytes.Length
            KeySource = "ExistingCompileProject"
        }
    }

    $keyBytes = [byte[]]::new(32)
    $rngProvider = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $rngProvider.GetBytes($keyBytes)
    }
    finally {
        $rngProvider.Dispose()
    }
    $script:StringEncryptionKeyBytes = $keyBytes
    $keyLiteral = ($keyBytes | ForEach-Object { "0x{0:X2}" -f $_ }) -join ", "

    $source = @"
using System;
using System.Text;

namespace EditorTools.AvatarRecovery
{
    internal static class AvatarRecoveryStringDecryptor
    {
        private const string BlobPrefix = "$StringEncryptionBlobPrefix";
        private static readonly byte[] _key = new byte[] { $keyLiteral };

        internal static string D(string encryptedBlob)
        {
            if (string.IsNullOrEmpty(encryptedBlob))
            {
                return string.Empty;
            }

            if (!encryptedBlob.StartsWith(BlobPrefix, StringComparison.Ordinal))
            {
                return string.Empty;
            }

            return D(Convert.FromBase64String(encryptedBlob.Substring(BlobPrefix.Length)));
        }

        internal static string D(byte[] encrypted)
        {
            if (encrypted == null || encrypted.Length == 0)
            {
                return string.Empty;
            }

            var result = new byte[encrypted.Length];
            for (int i = 0; i < encrypted.Length; i++)
            {
                result[i] = (byte)((encrypted[i] ^ _key[i % _key.Length]) - (i & 0xFF));
            }

            return Encoding.UTF8.GetString(result);
        }
    }
}
"@

    Write-TextUtf8NoBom -Path $sourcePath -Value $source
    return [PSCustomObject]@{
        Enabled = $true
        SourcePath = ConvertTo-FullPath $sourcePath
        KeyLength = $keyBytes.Length
    }
}

function Test-RuntimeIntegritySidecarFile {
    param(
        [Parameter(Mandatory = $true)][string]$DllPath,
        [Parameter(Mandatory = $true)][string]$SidecarPath,
        [Parameter(Mandatory = $true)][string]$ExpectedThumbprint
    )

    if (-not (Test-Path -LiteralPath $DllPath)) {
        throw "Runtime integrity DLL target was not found: $DllPath"
    }
    if (-not (Test-Path -LiteralPath $SidecarPath)) {
        throw "Runtime integrity sidecar was not found: $SidecarPath"
    }

    $sidecar = Get-Content -LiteralPath $SidecarPath -Raw | ConvertFrom-Json
    if ($sidecar.format -ne "AvatarRecovery runtime integrity signature v1") {
        throw "Unsupported runtime integrity sidecar format: $SidecarPath"
    }
    if ($sidecar.algorithm -ne "RSA-SHA256-PKCS1") {
        throw "Unsupported runtime integrity sidecar algorithm: $SidecarPath"
    }

    $actualHash = (Get-FileHash -LiteralPath $DllPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne $sidecar.targetSha256) {
        throw "Runtime integrity sidecar target hash mismatch: $SidecarPath"
    }

    $certificateBytes = [Convert]::FromBase64String($sidecar.signerCertificateBase64)
    $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($certificateBytes)
    try {
        $actualThumbprint = ($certificate.Thumbprint -replace '\s', '').ToUpperInvariant()
        if ($actualThumbprint -ne (($ExpectedThumbprint -replace '\s', '').ToUpperInvariant())) {
            throw "Runtime integrity signer thumbprint mismatch: $SidecarPath"
        }
        if ($actualThumbprint -ne (($sidecar.signerThumbprint -replace '\s', '').ToUpperInvariant())) {
            throw "Runtime integrity sidecar signer mismatch: $SidecarPath"
        }

        $publicKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($certificate)
        if ($null -eq $publicKey) {
            throw "Runtime integrity public key was not available: $SidecarPath"
        }
        try {
            $targetBytes = [System.IO.File]::ReadAllBytes((ConvertTo-FullPath $DllPath))
            $signatureBytes = [Convert]::FromBase64String($sidecar.signatureBase64)
            $verified = $publicKey.VerifyData(
                $targetBytes,
                $signatureBytes,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
            if (-not $verified) {
                throw "Runtime integrity sidecar signature verification failed: $SidecarPath"
            }
        }
        finally {
            $publicKey.Dispose()
        }
    }
    finally {
        $certificate.Dispose()
    }
}

function Write-RuntimeIntegritySidecar {
    param(
        [Parameter(Mandatory = $true)][string]$DllPath,
        [Parameter(Mandatory = $true)][string]$SidecarPath,
        [Parameter(Mandatory = $true)]$Context
    )

    if ($DisableRuntimeIntegrityGuard -or -not $Context.Required) {
        return [PSCustomObject]@{
            Enabled = $false
            Created = $false
            SidecarPath = ""
            Reason = if ($DisableRuntimeIntegrityGuard) { "DisabledBySwitch" } else { "UnsignedBuild" }
        }
    }

    $certificate = Get-CodeSigningCertificateFromContext -Context $Context
    if ($null -eq $certificate -or -not $certificate.HasPrivateKey) {
        throw "Runtime integrity sidecar certificate does not have a private key."
    }
    try {
        $privateKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($certificate)
        if ($null -eq $privateKey) {
            throw "Runtime integrity private key was not available."
        }
        try {
            $targetBytes = [System.IO.File]::ReadAllBytes((ConvertTo-FullPath $DllPath))
            $signatureBytes = $privateKey.SignData(
                $targetBytes,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
        }
        finally {
            $privateKey.Dispose()
        }
        $targetHash = (Get-FileHash -LiteralPath $DllPath -Algorithm SHA256).Hash.ToLowerInvariant()
        $certificateBytes = $certificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Cert)
        $signerThumbprint = (($certificate.Thumbprint -replace '\s', '').ToUpperInvariant())

        $sidecar = [ordered]@{
            format = "AvatarRecovery runtime integrity signature v1"
            algorithm = "RSA-SHA256-PKCS1"
            signedAtUtc = [DateTime]::UtcNow.ToString("o")
            target = "Editor/$AssemblyFileName"
            targetSha256 = $targetHash
            signerThumbprint = $signerThumbprint
            signerCertificateBase64 = [Convert]::ToBase64String($certificateBytes)
            signatureBase64 = [Convert]::ToBase64String($signatureBytes)
        }

        Write-TextUtf8NoBom -Path $SidecarPath -Value (($sidecar | ConvertTo-Json -Depth 10) + [Environment]::NewLine)
    }
    finally {
        $certificate.Dispose()
    }
    Test-RuntimeIntegritySidecarFile -DllPath $DllPath -SidecarPath $SidecarPath -ExpectedThumbprint $Context.ExpectedThumbprint

    return [PSCustomObject]@{
        Enabled = $true
        Created = $true
        SidecarPath = ConvertTo-FullPath $SidecarPath
        TargetSHA256 = $targetHash
        SignerThumbprint = $signerThumbprint
    }
}

function Get-XmlEscaped {
    param([AllowNull()][string]$Value)

    if ($null -eq $Value) {
        return ""
    }

    return [System.Security.SecurityElement]::Escape($Value)
}

function Get-RelativePathForReport {
    param(
        [Parameter(Mandatory = $true)][string]$RootPath,
        [Parameter(Mandatory = $true)][string]$Path
    )

    $root = (ConvertTo-FullPath $RootPath).TrimEnd('\') + '\'
    $rootUri = [Uri]$root
    $pathUri = [Uri](ConvertTo-FullPath $Path)
    return [Uri]::UnescapeDataString($rootUri.MakeRelativeUri($pathUri).ToString()).Replace('/', '\')
}

function New-SourceScanHit {
    param(
        [Parameter(Mandatory = $true)][string]$SourceRoot,
        [Parameter(Mandatory = $true)][string]$File,
        [Parameter(Mandatory = $true)][int]$Line,
        [Parameter(Mandatory = $true)][string]$Category,
        [Parameter(Mandatory = $true)][string]$Pattern,
        [Parameter(Mandatory = $true)][string]$Text,
        [AllowNull()][string]$Type = "",
        [AllowNull()][string]$Method = ""
    )

    $relativePath = Get-RelativePathForReport -RootPath $SourceRoot -Path $File
    $normalizedText = ($Text -replace '\s+', ' ').Trim()
    $key = "$relativePath|$Category|$Pattern|$normalizedText"
    return [PSCustomObject]@{
        File = $File
        RelativePath = $relativePath
        Line = $Line
        Category = $Category
        Pattern = $Pattern
        Text = $normalizedText
        Type = $Type
        Method = $Method
        Key = $key
    }
}

function Get-AllowlistSet {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Allowlist file was not found: $Path"
    }

    $set = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    Get-Content -LiteralPath $Path -Encoding UTF8 |
        ForEach-Object {
            $line = $_.Trim()
            if ($line.Length -gt 0 -and -not $line.StartsWith("#")) {
                [void]$set.Add($line)
            }
        }

    return $set
}

function Assert-SourceScanAllowlist {
    param(
        [Parameter(Mandatory = $true)][object]$Scan,
        [Parameter(Mandatory = $true)][string]$AllowlistPath
    )

    $allowed = Get-AllowlistSet -Path $AllowlistPath
    $hits = @(
        @($Scan.AttributeUsages) +
        @($Scan.ReflectionHits) +
        @($Scan.EditorPrefsHits) +
        @($Scan.SerializedObjectHits) +
        @($Scan.EnumToStringHits) +
        @($Scan.UiToolkitNameHits)
    )

    $unhandled = @($hits | Where-Object {
        $key = $_.Key
        $matched = $allowed.Contains($key)
        if (-not $matched) {
            foreach ($entry in $allowed) {
                if ($entry.Contains("*") -and $key -like $entry) {
                    $matched = $true
                    break
                }
            }
        }
        -not $matched
    })
    if ($unhandled.Count -gt 0) {
        $message = ($unhandled |
            Select-Object -First 25 |
            ForEach-Object { $_.Key }) -join [Environment]::NewLine
        throw "Reflection/Serialization allowlist に未登録の検出結果があります。Build\ReflectionSerializationAllowlist.txt に理由付きで登録してください。$([Environment]::NewLine)$message"
    }
}

function Get-SourceScan {
    param([Parameter(Mandatory = $true)][string]$SourceRoot)

    $sourceFiles = Get-ChildItem -LiteralPath $SourceRoot -Recurse -Filter "*.cs" -File
    # Windows PowerShell 5.1 では -LiteralPath と -Include の併用時に
    # 拡張子フィルターが適用されないため、列挙後に明示的に絞り込む。
    $uiToolkitFiles = @(
        Get-ChildItem -LiteralPath $SourceRoot -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -in @(".uxml", ".uss") }
    )
    $attributeMethods = New-Object System.Collections.Generic.List[object]
    $attributeUsages = New-Object System.Collections.Generic.List[object]
    $vrcSdkCallbackTypes = New-Object System.Collections.Generic.List[string]
    $editorWindowTypes = New-Object System.Collections.Generic.List[string]
    $enumTypes = New-Object System.Collections.Generic.List[string]
    $unityMessageHits = New-Object System.Collections.Generic.List[object]
    $reflectionHits = New-Object System.Collections.Generic.List[object]
    $editorPrefsHits = New-Object System.Collections.Generic.List[object]
    $serializedObjectHits = New-Object System.Collections.Generic.List[object]
    $enumToStringHits = New-Object System.Collections.Generic.List[object]

    foreach ($file in $sourceFiles) {
        $lines = Get-Content -LiteralPath $file.FullName -Encoding UTF8
        $namespace = "EditorTools.AvatarRecovery"
        $currentType = $null
        $pendingAttributes = New-Object System.Collections.Generic.List[string]

        for ($i = 0; $i -lt $lines.Count; $i++) {
            $line = $lines[$i]
            $lineNumber = $i + 1

            if ($line -match '^\s*namespace\s+([A-Za-z0-9_.]+)') {
                $namespace = $Matches[1]
            }

            if ($line -match '\b(class|struct|enum)\s+([A-Za-z_][A-Za-z0-9_]*)') {
                $typeKind = $Matches[1]
                $typeName = "$namespace.$($Matches[2])"
                if ($typeKind -eq "enum") {
                    [void]$enumTypes.Add($typeName)
                    continue
                }

                $currentType = $typeName
                if ($line -match '\bEditorWindow\b') {
                    [void]$editorWindowTypes.Add($typeName)
                }

                if ($line -match 'IVRCSDK[A-Za-z0-9_]*Callback') {
                    [void]$vrcSdkCallbackTypes.Add($typeName)
                }
            }

            foreach ($pattern in $AttributeContractPatterns) {
                if ($line -match "^\s*\[\s*$pattern\b") {
                    [void]$attributeUsages.Add((New-SourceScanHit `
                        -SourceRoot $SourceRoot `
                        -File $file.FullName `
                        -Line $lineNumber `
                        -Category "AttributeContract" `
                        -Pattern $pattern `
                        -Text $line `
                        -Type $currentType `
                        -Method ""))
                    break
                }
            }

            if ($line -match '^\s*\[[^\]]+\]') {
                [void]$pendingAttributes.Add($line.Trim())
                continue
            }

            $methodMatch = [regex]::Match(
                $line,
                '^\s*(?:public|private|internal|protected|static|sealed|override|virtual|new|async|\s)+\s+(?:[A-Za-z_][A-Za-z0-9_<>,\[\].?\s]*\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*\(')
            if ($methodMatch.Success) {
                $methodName = $methodMatch.Groups[1].Value
                if ($UnityMagicMethods -contains $methodName) {
                    [void]$unityMessageHits.Add([PSCustomObject]@{
                        File = $file.FullName
                        RelativePath = Get-RelativePathForReport -RootPath $SourceRoot -Path $file.FullName
                        Line = $lineNumber
                        Type = $currentType
                        Method = $methodName
                    })
                }

                if ($pendingAttributes.Count -gt 0 -and $currentType) {
                    [void]$attributeMethods.Add([PSCustomObject]@{
                        File = $file.FullName
                        RelativePath = Get-RelativePathForReport -RootPath $SourceRoot -Path $file.FullName
                        Line = $lineNumber
                        Type = $currentType
                        Method = $methodName
                        Attributes = @($pendingAttributes)
                    })
                }
            }

            foreach ($pattern in $ReflectionPatterns) {
                if ($line -match $pattern) {
                    [void]$reflectionHits.Add((New-SourceScanHit `
                        -SourceRoot $SourceRoot `
                        -File $file.FullName `
                        -Line $lineNumber `
                        -Category "Reflection" `
                        -Pattern $pattern `
                        -Text $line `
                        -Type $currentType `
                        -Method ""))
                    break
                }
            }

            if ($line -match '\bEditorPrefs\b|EditorPrefsHelper') {
                [void]$editorPrefsHits.Add((New-SourceScanHit `
                    -SourceRoot $SourceRoot `
                    -File $file.FullName `
                    -Line $lineNumber `
                    -Category "EditorPrefs" `
                    -Pattern "EditorPrefs" `
                    -Text $line `
                    -Type $currentType `
                    -Method ""))
            }

            if ($line -match '\bSerializedObject\b|\bScriptableObject\b|\bSerializedProperty\b|\bFindProperty\s*\(|\bFindPropertyRelative\s*\(|SerializeField|SerializeReference|FormerlySerializedAs') {
                [void]$serializedObjectHits.Add((New-SourceScanHit `
                    -SourceRoot $SourceRoot `
                    -File $file.FullName `
                    -Line $lineNumber `
                    -Category "Serialization" `
                    -Pattern "SerializedContract" `
                    -Text $line `
                    -Type $currentType `
                    -Method ""))
            }

            if ($line -match '\b(Enum|Policy|Mode|Type|Platform|Version)\b.*\.ToString\s*\(\s*\)') {
                [void]$enumToStringHits.Add((New-SourceScanHit `
                    -SourceRoot $SourceRoot `
                    -File $file.FullName `
                    -Line $lineNumber `
                    -Category "EnumToString" `
                    -Pattern ".ToString" `
                    -Text $line `
                    -Type $currentType `
                    -Method ""))
            }

            if ($line.Trim().Length -gt 0 -and -not ($line -match '^\s*\[[^\]]+\]')) {
                $pendingAttributes.Clear()
            }
        }
    }

    $uiToolkitNameHits = New-Object System.Collections.Generic.List[object]
    foreach ($file in $uiToolkitFiles) {
        $lines = Get-Content -LiteralPath $file.FullName -Encoding UTF8
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $line = $lines[$i]
            foreach ($pattern in @("binding-path=", "name=", "type=")) {
                if ($line -match $pattern) {
                    [void]$uiToolkitNameHits.Add((New-SourceScanHit `
                        -SourceRoot $SourceRoot `
                        -File $file.FullName `
                        -Line ($i + 1) `
                        -Category "UiToolkitNameReference" `
                        -Pattern $pattern `
                        -Text $line `
                        -Type "" `
                        -Method ""))
                    break
                }
            }
        }
    }

    return [PSCustomObject]@{
        GeneratedAt = (Get-Date).ToString("o")
        SourceRoot = (ConvertTo-FullPath $SourceRoot)
        UnityMagicMethods = @($unityMessageHits.ToArray())
        AttributeMethods = @($attributeMethods.ToArray())
        AttributeUsages = @($attributeUsages.ToArray())
        VrcSdkCallbackTypes = @($vrcSdkCallbackTypes | Sort-Object -Unique)
        EditorWindowTypes = @($editorWindowTypes | Sort-Object -Unique)
        EnumTypes = @($enumTypes | Sort-Object -Unique)
        ReflectionHits = @($reflectionHits.ToArray())
        EditorPrefsHits = @($editorPrefsHits.ToArray())
        SerializedObjectHits = @($serializedObjectHits.ToArray())
        EnumToStringHits = @($enumToStringHits.ToArray())
        UiToolkitNameHits = @($uiToolkitNameHits.ToArray())
    }
}

function Get-AssemblySearchPaths {
    param([Parameter(Mandatory = $true)][string]$UnityProjectRoot)

    $paths = New-Object System.Collections.Generic.List[string]
    $unityManaged = Join-Path (Split-Path -Parent $UnityExe) "Data\Managed"
    foreach ($path in @(
        (Join-Path $UnityProjectRoot "Library\ScriptAssemblies"),
        $unityManaged,
        (Join-Path $unityManaged "UnityEngine"),
        (Join-Path $unityManaged "UnityEditor")
    )) {
        if (Test-Path $path) {
            [void]$paths.Add((ConvertTo-FullPath $path))
        }
    }

    $packagesPath = Join-Path $UnityProjectRoot "Packages"
    if (Test-Path $packagesPath) {
        Get-ChildItem -LiteralPath $packagesPath -Recurse -Filter "*.dll" -File |
            Select-Object -ExpandProperty DirectoryName -Unique |
            ForEach-Object {
                [void]$paths.Add((ConvertTo-FullPath $_))
            }
    }

    return @($paths | Sort-Object -Unique)
}

function Test-PublicApiAllowlist {
    param(
        [Parameter(Mandatory = $true)][string]$DllPath,
        [Parameter(Mandatory = $true)][string]$AllowlistPath,
        [Parameter(Mandatory = $true)][string[]]$AssemblySearchPaths
    )

    $allowed = @(Get-AllowlistSet -Path $AllowlistPath | Sort-Object)

    $cecilPath = Get-ChildItem -LiteralPath (Join-Path $WorkRoot "tools\obfuscar") -Recurse -Filter "Mono.Cecil.dll" |
        Where-Object { $_.FullName -match '\\net8\.0\\' } |
        Select-Object -First 1 -ExpandProperty FullName
    if ([string]::IsNullOrWhiteSpace($cecilPath)) {
        $cecilPath = Get-ChildItem -LiteralPath (Join-Path $WorkRoot "tools\obfuscar") -Recurse -Filter "Mono.Cecil.dll" |
            Select-Object -First 1 -ExpandProperty FullName
    }
    if ([string]::IsNullOrWhiteSpace($cecilPath)) {
        throw "Mono.Cecil.dll was not found under Obfuscar tool directory."
    }
    if ($null -eq ("Mono.Cecil.AssemblyDefinition" -as [type])) {
        Add-Type -Path $cecilPath
    }

    $readerParameters = [Mono.Cecil.ReaderParameters]::new()
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $DllPath), $readerParameters)
    try {
        $allTypes = New-Object System.Collections.Generic.List[object]
        function Add-CecilType {
            param([Parameter(Mandatory = $true)][object]$TypeDefinition)
            [void]$allTypes.Add($TypeDefinition)
            foreach ($nestedType in $TypeDefinition.NestedTypes) {
                Add-CecilType -TypeDefinition $nestedType
            }
        }

        foreach ($type in $assembly.MainModule.Types) {
            Add-CecilType -TypeDefinition $type
        }

        $exportedTypes = @($allTypes |
            Where-Object { $_.IsPublic -and $_.FullName -ne "<Module>" } |
            ForEach-Object { $_.FullName -replace '/', '+' } |
            Sort-Object -Unique)

        $comparison = @(Compare-Object -ReferenceObject $allowed -DifferenceObject $exportedTypes)
        if ($comparison.Count -gt 0) {
            $details = ($comparison |
                ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) -join [Environment]::NewLine
            throw "公開APIが許可リストと一致しません。Build\PublicApiAllowlist.txt を確認してください。$([Environment]::NewLine)$details"
        }

        $publicMethodCount = 0
        foreach ($type in $allTypes | Where-Object { $_.IsPublic }) {
            $publicMethodCount += @($type.Methods | Where-Object { $_.IsPublic }).Count
        }

        return [PSCustomObject]@{
            PublicTypes = $exportedTypes
            PublicTypeCount = $exportedTypes.Count
            PublicMethodCount = $publicMethodCount
            NonPublicTypeCount = @($allTypes | Where-Object { -not $_.IsPublic -and -not $_.IsNestedPublic }).Count
        }
    }
    finally {
        $assembly.Dispose()
    }
}

function Get-MonoCecilPath {
    $cecilPath = Get-ChildItem -LiteralPath (Join-Path $WorkRoot "tools\obfuscar") -Recurse -Filter "Mono.Cecil.dll" |
        Where-Object { $_.FullName -match '\\net8\.0\\' } |
        Select-Object -First 1 -ExpandProperty FullName
    if ([string]::IsNullOrWhiteSpace($cecilPath)) {
        $cecilPath = Get-ChildItem -LiteralPath (Join-Path $WorkRoot "tools\obfuscar") -Recurse -Filter "Mono.Cecil.dll" |
            Select-Object -First 1 -ExpandProperty FullName
    }
    if ([string]::IsNullOrWhiteSpace($cecilPath)) {
        throw "Mono.Cecil.dll was not found under Obfuscar tool directory."
    }
    return $cecilPath
}

function Ensure-MonoCecilLoaded {
    if ($null -eq ("Mono.Cecil.AssemblyDefinition" -as [type])) {
        Add-Type -Path (Get-MonoCecilPath)
    }
}

function Get-CecilTypeDefinitions {
    param([Parameter(Mandatory = $true)][object]$Assembly)

    $allTypes = New-Object System.Collections.Generic.List[object]

    function Add-CecilTypeDefinition {
        param([Parameter(Mandatory = $true)][object]$TypeDefinition)

        [void]$allTypes.Add($TypeDefinition)
        foreach ($nestedType in $TypeDefinition.NestedTypes) {
            Add-CecilTypeDefinition -TypeDefinition $nestedType
        }
    }

    foreach ($type in $Assembly.MainModule.Types) {
        Add-CecilTypeDefinition -TypeDefinition $type
    }

    return @($allTypes.ToArray())
}

function Test-CecilGeneratedCodeProducer {
    param(
        [Parameter(Mandatory = $true)][object]$Type,
        [Parameter(Mandatory = $true)][string]$Producer
    )

    foreach ($attribute in $Type.CustomAttributes) {
        if ($attribute.AttributeType.FullName -ne "System.CodeDom.Compiler.GeneratedCodeAttribute" -or
            $attribute.ConstructorArguments.Count -lt 1) {
            continue
        }

        if ([string]::Equals(
                [string]$attribute.ConstructorArguments[0].Value,
                $Producer,
                [StringComparison]::Ordinal)) {
            return $true
        }
    }

    return $false
}

function Get-CecilRemovedTypeReferenceName {
    param(
        [AllowNull()][object]$Reference,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [int]$Depth = 0
    )

    if ($null -eq $Reference) {
        return $null
    }
    if ($Depth -gt 64) {
        throw "Cecil type reference graph exceeded the fail-closed depth limit."
    }

    if ($Reference -is [Mono.Cecil.TypeReference]) {
        $normalizedName = $Reference.FullName -replace '/', '+'
        $isCandidate = $false
        foreach ($rootName in $RemovalContext.RootNames) {
            if ([string]::Equals($normalizedName, $rootName, [StringComparison]::Ordinal) -or
                $normalizedName.StartsWith("$rootName+", [StringComparison]::Ordinal)) {
                $isCandidate = $true
                break
            }
        }

        if ($isCandidate) {
            $resolved = $null
            try {
                $resolved = $Reference.Resolve()
            }
            catch {
                throw "Build-only type candidate could not be resolved safely: $normalizedName"
            }
            if ($null -eq $resolved) {
                throw "Build-only type candidate resolved to null: $normalizedName"
            }

            $topLevelType = $resolved
            while ($topLevelType.IsNested -and $null -ne $topLevelType.DeclaringType) {
                $topLevelType = $topLevelType.DeclaringType
            }
            if ([object]::ReferenceEquals($topLevelType.Module, $RemovalContext.Module) -and
                $RemovalContext.RootTokens.Contains($topLevelType.MetadataToken.ToInt32())) {
                return $normalizedName
            }
        }

        if ($Reference -is [Mono.Cecil.TypeSpecification] -and $null -ne $Reference.ElementType) {
            $match = Get-CecilRemovedTypeReferenceName `
                -Reference $Reference.ElementType `
                -RemovalContext $RemovalContext `
                -Depth ($Depth + 1)
            if ($null -ne $match) {
                return $match
            }
        }

        if ($null -ne $Reference.PSObject.Properties["ModifierType"] -and
            $null -ne $Reference.ModifierType) {
            $match = Get-CecilRemovedTypeReferenceName `
                -Reference $Reference.ModifierType `
                -RemovalContext $RemovalContext `
                -Depth ($Depth + 1)
            if ($null -ne $match) {
                return $match
            }
        }

        if ($null -ne $Reference.PSObject.Properties["GenericArguments"]) {
            foreach ($genericArgument in $Reference.GenericArguments) {
                $match = Get-CecilRemovedTypeReferenceName `
                    -Reference $genericArgument `
                    -RemovalContext $RemovalContext `
                    -Depth ($Depth + 1)
                if ($null -ne $match) {
                    return $match
                }
            }
        }

        if ($Reference -is [Mono.Cecil.FunctionPointerType]) {
            $match = Get-CecilRemovedTypeReferenceName `
                -Reference $Reference.ReturnType `
                -RemovalContext $RemovalContext `
                -Depth ($Depth + 1)
            if ($null -ne $match) {
                return $match
            }
            foreach ($parameter in $Reference.Parameters) {
                $match = Get-CecilRemovedTypeReferenceName `
                    -Reference $parameter.ParameterType `
                    -RemovalContext $RemovalContext `
                    -Depth ($Depth + 1)
                if ($null -ne $match) {
                    return $match
                }
            }
        }
    }

    return $null
}

function Assert-CecilTypeReferenceDoesNotTargetRemovedType {
    param(
        [AllowNull()][object]$Reference,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    $match = Get-CecilRemovedTypeReferenceName `
        -Reference $Reference `
        -RemovalContext $RemovalContext
    if ($null -ne $match) {
        throw "$ReferenceContext references build-only type $match."
    }
}

function Assert-CecilMethodReferenceDoesNotTargetRemovedType {
    param(
        [AllowNull()][object]$MethodReference,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    if ($null -eq $MethodReference) {
        return
    }
    Assert-CecilTypeReferenceDoesNotTargetRemovedType `
        -Reference $MethodReference.DeclaringType `
        -RemovalContext $RemovalContext `
        -ReferenceContext "$ReferenceContext declaring type"
    Assert-CecilTypeReferenceDoesNotTargetRemovedType `
        -Reference $MethodReference.ReturnType `
        -RemovalContext $RemovalContext `
        -ReferenceContext "$ReferenceContext return type"
    foreach ($parameter in $MethodReference.Parameters) {
        Assert-CecilTypeReferenceDoesNotTargetRemovedType `
            -Reference $parameter.ParameterType `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$ReferenceContext parameter"
    }
    if ($null -ne $MethodReference.PSObject.Properties["GenericArguments"]) {
        foreach ($genericArgument in $MethodReference.GenericArguments) {
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $genericArgument `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$ReferenceContext generic argument"
        }
    }
}

function Assert-CecilFieldReferenceDoesNotTargetRemovedType {
    param(
        [AllowNull()][object]$FieldReference,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    if ($null -eq $FieldReference) {
        return
    }
    Assert-CecilTypeReferenceDoesNotTargetRemovedType `
        -Reference $FieldReference.DeclaringType `
        -RemovalContext $RemovalContext `
        -ReferenceContext "$ReferenceContext declaring type"
    Assert-CecilTypeReferenceDoesNotTargetRemovedType `
        -Reference $FieldReference.FieldType `
        -RemovalContext $RemovalContext `
        -ReferenceContext "$ReferenceContext field type"

    if (($FieldReference.DeclaringType.FullName -replace '/', '+') -eq "<PrivateImplementationDetails>") {
        $resolvedField = $null
        try {
            $resolvedField = $FieldReference.Resolve()
        }
        catch {
            throw "$ReferenceContext private data field could not be resolved safely."
        }
        if ($null -eq $resolvedField) {
            throw "$ReferenceContext private data field resolved to null."
        }
        if ([object]::ReferenceEquals($resolvedField.Module, $RemovalContext.Module) -and
            $RemovalContext.PrivateFieldNames.Contains($resolvedField.FullName)) {
            throw "$ReferenceContext references removed private data field $($resolvedField.FullName)."
        }
    }
}

function Assert-CecilCallSiteDoesNotTargetRemovedType {
    param(
        [AllowNull()][object]$CallSite,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    if ($null -eq $CallSite) {
        return
    }
    Assert-CecilTypeReferenceDoesNotTargetRemovedType `
        -Reference $CallSite.ReturnType `
        -RemovalContext $RemovalContext `
        -ReferenceContext "$ReferenceContext return type"
    foreach ($parameter in $CallSite.Parameters) {
        Assert-CecilTypeReferenceDoesNotTargetRemovedType `
            -Reference $parameter.ParameterType `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$ReferenceContext parameter"
    }
}

function Assert-CecilCustomAttributeArgumentDoesNotTargetRemovedType {
    param(
        [AllowNull()][object]$Argument,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    if ($null -eq $Argument) {
        return
    }
    if ($null -ne $Argument.PSObject.Properties["Type"]) {
        Assert-CecilTypeReferenceDoesNotTargetRemovedType `
            -Reference $Argument.Type `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$ReferenceContext argument type"
    }
    if ($null -eq $Argument.PSObject.Properties["Value"]) {
        return
    }

    $value = $Argument.Value
    if ($value -is [Mono.Cecil.TypeReference]) {
        Assert-CecilTypeReferenceDoesNotTargetRemovedType `
            -Reference $value `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$ReferenceContext type value"
    }
    elseif ($value -is [Array]) {
        foreach ($item in $value) {
            Assert-CecilCustomAttributeArgumentDoesNotTargetRemovedType `
                -Argument $item `
                -RemovalContext $RemovalContext `
                -ReferenceContext $ReferenceContext
        }
    }
    elseif ($null -ne $value -and
        $value.GetType().FullName -eq "Mono.Cecil.CustomAttributeArgument") {
        Assert-CecilCustomAttributeArgumentDoesNotTargetRemovedType `
            -Argument $value `
            -RemovalContext $RemovalContext `
            -ReferenceContext $ReferenceContext
    }
}

function Assert-CecilCustomAttributesDoNotTargetRemovedType {
    param(
        [AllowNull()][object]$Provider,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    if ($null -eq $Provider -or
        $null -eq $Provider.PSObject.Properties["CustomAttributes"]) {
        return
    }
    foreach ($attribute in $Provider.CustomAttributes) {
        Assert-CecilTypeReferenceDoesNotTargetRemovedType `
            -Reference $attribute.AttributeType `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$ReferenceContext custom attribute"
        Assert-CecilMethodReferenceDoesNotTargetRemovedType `
            -MethodReference $attribute.Constructor `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$ReferenceContext custom attribute constructor"
        foreach ($argument in $attribute.ConstructorArguments) {
            Assert-CecilCustomAttributeArgumentDoesNotTargetRemovedType `
                -Argument $argument `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$ReferenceContext custom attribute"
        }
        foreach ($namedArgument in $attribute.Fields) {
            Assert-CecilCustomAttributeArgumentDoesNotTargetRemovedType `
                -Argument $namedArgument.Argument `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$ReferenceContext custom attribute"
        }
        foreach ($namedArgument in $attribute.Properties) {
            Assert-CecilCustomAttributeArgumentDoesNotTargetRemovedType `
                -Argument $namedArgument.Argument `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$ReferenceContext custom attribute"
        }
    }
}

function Assert-CecilSecurityDeclarationsDoNotTargetRemovedType {
    param(
        [AllowNull()][object]$Provider,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    if ($null -eq $Provider -or
        $null -eq $Provider.PSObject.Properties["SecurityDeclarations"]) {
        return
    }
    foreach ($declaration in $Provider.SecurityDeclarations) {
        foreach ($securityAttribute in $declaration.SecurityAttributes) {
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $securityAttribute.AttributeType `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$ReferenceContext security attribute"
            foreach ($namedArgument in $securityAttribute.Fields) {
                Assert-CecilCustomAttributeArgumentDoesNotTargetRemovedType `
                    -Argument $namedArgument.Argument `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$ReferenceContext security attribute"
            }
            foreach ($namedArgument in $securityAttribute.Properties) {
                Assert-CecilCustomAttributeArgumentDoesNotTargetRemovedType `
                    -Argument $namedArgument.Argument `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$ReferenceContext security attribute"
            }
        }
    }
}

function Assert-CecilMarshalInfoDoesNotTargetRemovedType {
    param(
        [AllowNull()][object]$MarshalInfo,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    if ($null -eq $MarshalInfo -or
        $null -eq $MarshalInfo.PSObject.Properties["ManagedType"] -or
        $null -eq $MarshalInfo.ManagedType) {
        return
    }
    if ($MarshalInfo.ManagedType -is [Mono.Cecil.TypeReference]) {
        Assert-CecilTypeReferenceDoesNotTargetRemovedType `
            -Reference $MarshalInfo.ManagedType `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$ReferenceContext custom marshaler"
        return
    }

    $managedTypeName = [string]$MarshalInfo.ManagedType -replace '/', '+'
    foreach ($rootName in $RemovalContext.RootNames) {
        if ([string]::Equals($managedTypeName, $rootName, [StringComparison]::Ordinal) -or
            $managedTypeName.StartsWith("$rootName+", [StringComparison]::Ordinal)) {
            throw "$ReferenceContext custom marshaler names build-only type $managedTypeName."
        }
    }
}

function Assert-CecilGenericParametersDoNotTargetRemovedType {
    param(
        [AllowNull()][object]$GenericParameters,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][string]$ReferenceContext
    )

    foreach ($genericParameter in @($GenericParameters)) {
        Assert-CecilCustomAttributesDoNotTargetRemovedType `
            -Provider $genericParameter `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$ReferenceContext generic parameter"
        foreach ($constraint in $genericParameter.Constraints) {
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $constraint.ConstraintType `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$ReferenceContext generic constraint"
            Assert-CecilCustomAttributesDoNotTargetRemovedType `
                -Provider $constraint `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$ReferenceContext generic constraint"
        }
    }
}

function Assert-CecilAssemblyDoesNotReferenceRemovedTypes {
    param(
        [Parameter(Mandatory = $true)][object]$Assembly,
        [Parameter(Mandatory = $true)][object]$RemovalContext,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()]
        [System.Collections.Generic.HashSet[int]]$IgnoredRootTokens,
        [switch]$RunModuleReferenceSafetyNet
    )

    if ($Assembly.Modules.Count -ne 1) {
        throw "Expected a single-module AvatarRecovery assembly, but found $($Assembly.Modules.Count)."
    }

    Assert-CecilCustomAttributesDoNotTargetRemovedType `
        -Provider $Assembly `
        -RemovalContext $RemovalContext `
        -ReferenceContext "assembly"
    Assert-CecilSecurityDeclarationsDoNotTargetRemovedType `
        -Provider $Assembly `
        -RemovalContext $RemovalContext `
        -ReferenceContext "assembly"

    $module = $Assembly.MainModule
    Assert-CecilCustomAttributesDoNotTargetRemovedType `
        -Provider $module `
        -RemovalContext $RemovalContext `
        -ReferenceContext "module"

    foreach ($exportedType in $module.ExportedTypes) {
        $exportedName = $exportedType.FullName -replace '/', '+'
        foreach ($rootName in $RemovalContext.RootNames) {
            if ([string]::Equals($exportedName, $rootName, [StringComparison]::Ordinal) -or
                $exportedName.StartsWith("$rootName+", [StringComparison]::Ordinal)) {
                throw "Module exports build-only type $exportedName."
            }
        }
    }

    foreach ($type in Get-CecilTypeDefinitions -Assembly $Assembly) {
        $topLevelType = $type
        while ($topLevelType.IsNested -and $null -ne $topLevelType.DeclaringType) {
            $topLevelType = $topLevelType.DeclaringType
        }
        $topLevelToken = $topLevelType.MetadataToken.ToInt32()
        if ([object]::ReferenceEquals($topLevelType.Module, $module) -and
            $IgnoredRootTokens.Contains($topLevelToken)) {
            continue
        }

        $typeName = $type.FullName -replace '/', '+'
        foreach ($rootName in $RemovalContext.RootNames) {
            if ([string]::Equals($typeName, $rootName, [StringComparison]::Ordinal) -or
                $typeName.StartsWith("$rootName+", [StringComparison]::Ordinal)) {
                throw "Build-only type remained outside the ignored removal subtree: $typeName"
            }
        }

        Assert-CecilTypeReferenceDoesNotTargetRemovedType `
            -Reference $type.BaseType `
            -RemovalContext $RemovalContext `
            -ReferenceContext "$typeName base type"
        Assert-CecilCustomAttributesDoNotTargetRemovedType `
            -Provider $type `
            -RemovalContext $RemovalContext `
            -ReferenceContext $typeName
        Assert-CecilSecurityDeclarationsDoNotTargetRemovedType `
            -Provider $type `
            -RemovalContext $RemovalContext `
            -ReferenceContext $typeName
        Assert-CecilGenericParametersDoNotTargetRemovedType `
            -GenericParameters $type.GenericParameters `
            -RemovalContext $RemovalContext `
            -ReferenceContext $typeName

        foreach ($interface in $type.Interfaces) {
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $interface.InterfaceType `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$typeName interface"
            Assert-CecilCustomAttributesDoNotTargetRemovedType `
                -Provider $interface `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$typeName interface"
        }

        foreach ($field in $type.Fields) {
            $fieldContext = "$typeName::$($field.Name)"
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $field.FieldType `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$fieldContext field type"
            Assert-CecilCustomAttributesDoNotTargetRemovedType `
                -Provider $field `
                -RemovalContext $RemovalContext `
                -ReferenceContext $fieldContext
            Assert-CecilMarshalInfoDoesNotTargetRemovedType `
                -MarshalInfo $field.MarshalInfo `
                -RemovalContext $RemovalContext `
                -ReferenceContext $fieldContext
        }

        foreach ($method in $type.Methods) {
            $methodContext = "$typeName::$($method.Name)"
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $method.ReturnType `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$methodContext return type"
            Assert-CecilCustomAttributesDoNotTargetRemovedType `
                -Provider $method `
                -RemovalContext $RemovalContext `
                -ReferenceContext $methodContext
            Assert-CecilSecurityDeclarationsDoNotTargetRemovedType `
                -Provider $method `
                -RemovalContext $RemovalContext `
                -ReferenceContext $methodContext
            Assert-CecilGenericParametersDoNotTargetRemovedType `
                -GenericParameters $method.GenericParameters `
                -RemovalContext $RemovalContext `
                -ReferenceContext $methodContext
            Assert-CecilCustomAttributesDoNotTargetRemovedType `
                -Provider $method.MethodReturnType `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$methodContext return metadata"
            Assert-CecilMarshalInfoDoesNotTargetRemovedType `
                -MarshalInfo $method.MethodReturnType.MarshalInfo `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$methodContext return metadata"

            foreach ($parameter in $method.Parameters) {
                Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                    -Reference $parameter.ParameterType `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$methodContext parameter $($parameter.Name)"
                Assert-CecilCustomAttributesDoNotTargetRemovedType `
                    -Provider $parameter `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$methodContext parameter $($parameter.Name)"
                Assert-CecilMarshalInfoDoesNotTargetRemovedType `
                    -MarshalInfo $parameter.MarshalInfo `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$methodContext parameter $($parameter.Name)"
            }
            foreach ($override in $method.Overrides) {
                Assert-CecilMethodReferenceDoesNotTargetRemovedType `
                    -MethodReference $override `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$methodContext override"
            }

            if (-not $method.HasBody) {
                continue
            }
            foreach ($variable in $method.Body.Variables) {
                Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                    -Reference $variable.VariableType `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$methodContext local"
            }
            foreach ($handler in $method.Body.ExceptionHandlers) {
                Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                    -Reference $handler.CatchType `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$methodContext catch"
            }
            foreach ($instruction in $method.Body.Instructions) {
                $operand = $instruction.Operand
                $instructionContext = "$methodContext IL_$($instruction.Offset.ToString('x4'))"
                if ($operand -is [Mono.Cecil.MethodReference]) {
                    Assert-CecilMethodReferenceDoesNotTargetRemovedType `
                        -MethodReference $operand `
                        -RemovalContext $RemovalContext `
                        -ReferenceContext $instructionContext
                }
                elseif ($operand -is [Mono.Cecil.FieldReference]) {
                    Assert-CecilFieldReferenceDoesNotTargetRemovedType `
                        -FieldReference $operand `
                        -RemovalContext $RemovalContext `
                        -ReferenceContext $instructionContext
                }
                elseif ($operand -is [Mono.Cecil.TypeReference]) {
                    Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                        -Reference $operand `
                        -RemovalContext $RemovalContext `
                        -ReferenceContext $instructionContext
                }
                elseif ($operand -is [Mono.Cecil.CallSite]) {
                    Assert-CecilCallSiteDoesNotTargetRemovedType `
                        -CallSite $operand `
                        -RemovalContext $RemovalContext `
                        -ReferenceContext $instructionContext
                }
            }
        }

        foreach ($property in $type.Properties) {
            $propertyContext = "$typeName::$($property.Name)"
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $property.PropertyType `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$propertyContext property type"
            foreach ($parameter in $property.Parameters) {
                Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                    -Reference $parameter.ParameterType `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$propertyContext parameter"
                Assert-CecilCustomAttributesDoNotTargetRemovedType `
                    -Provider $parameter `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "$propertyContext parameter"
            }
            Assert-CecilCustomAttributesDoNotTargetRemovedType `
                -Provider $property `
                -RemovalContext $RemovalContext `
                -ReferenceContext $propertyContext
        }

        foreach ($event in $type.Events) {
            $eventContext = "$typeName::$($event.Name)"
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $event.EventType `
                -RemovalContext $RemovalContext `
                -ReferenceContext "$eventContext event type"
            Assert-CecilCustomAttributesDoNotTargetRemovedType `
                -Provider $event `
                -RemovalContext $RemovalContext `
                -ReferenceContext $eventContext
        }
    }

    if ($RunModuleReferenceSafetyNet) {
        foreach ($typeReference in $module.GetTypeReferences()) {
            Assert-CecilTypeReferenceDoesNotTargetRemovedType `
                -Reference $typeReference `
                -RemovalContext $RemovalContext `
                -ReferenceContext "module type reference safety net"
        }
        foreach ($memberReference in $module.GetMemberReferences()) {
            if ($memberReference -is [Mono.Cecil.MethodReference]) {
                Assert-CecilMethodReferenceDoesNotTargetRemovedType `
                    -MethodReference $memberReference `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "module member reference safety net"
            }
            elseif ($memberReference -is [Mono.Cecil.FieldReference]) {
                Assert-CecilFieldReferenceDoesNotTargetRemovedType `
                    -FieldReference $memberReference `
                    -RemovalContext $RemovalContext `
                    -ReferenceContext "module member reference safety net"
            }
        }
    }
}

function Remove-NonRuntimeBuildMetadata {
    param([Parameter(Mandatory = $true)][string]$Path)

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $tempPath = "$Path.build-metadata.tmp"
    if (Test-Path -LiteralPath $tempPath) {
        Remove-Item -LiteralPath $tempPath -Force
    }
    $wroteOutput = $false
    $removedTypes = New-Object System.Collections.Generic.List[string]
    $removedPrivateDataFields = New-Object System.Collections.Generic.List[object]
    $removedLegacyPrivateDataFields = New-Object System.Collections.Generic.List[object]
    $privateDataFieldTokens = [System.Collections.Generic.HashSet[int]]::new()
    $monoScriptPrivateDataFieldTokens = [System.Collections.Generic.HashSet[int]]::new()
    $monoScriptMetadataTypeCount = 0

    try {
        $typesToRemove = New-Object System.Collections.Generic.List[object]
        $allTypes = @(Get-CecilTypeDefinitions -Assembly $assembly)
        foreach ($type in $allTypes) {
            $hasMonoScriptProducer = Test-CecilGeneratedCodeProducer `
                -Type $type `
                -Producer "Unity.MonoScriptGenerator.MonoScriptInfoGenerator"
            $monoScriptGetMethods = @($type.Methods | Where-Object {
                $_.Name -eq $UnityMonoScriptMetadataMethodName
            })
            $hasMonoScriptGetMethod = (
                $monoScriptGetMethods.Count -eq 1 -and
                $monoScriptGetMethods[0].IsStatic -and
                $monoScriptGetMethods[0].IsPrivate -and
                $monoScriptGetMethods[0].Parameters.Count -eq 0 -and
                $monoScriptGetMethods[0].HasBody -and
                $monoScriptGetMethods[0].ReturnType.FullName -eq
                    "$UnityMonoScriptMetadataTypeName/MonoScriptData")
            $isMonoScriptMetadata = (
                $type.FullName -eq $UnityMonoScriptMetadataTypeName -and
                $hasMonoScriptProducer -and
                $hasMonoScriptGetMethod)
            if ($type.FullName -eq $UnityMonoScriptMetadataTypeName -and -not $isMonoScriptMetadata) {
                throw "Unity MonoScript metadata type did not match the expected generated contract: $($type.FullName)"
            }
            $isLegacyRuntimeGuard = (($type.FullName -replace '/', '+') -eq $RuntimeIntegrityGuardTypeName)
            $isLegacyStringDecryptor = (($type.FullName -replace '/', '+') -eq $StringDecryptorTypeName)
            if (-not $isMonoScriptMetadata -and -not $isLegacyRuntimeGuard -and -not $isLegacyStringDecryptor) {
                continue
            }

            if ($isMonoScriptMetadata) {
                $monoScriptMetadataTypeCount++
            }

            foreach ($method in $type.Methods) {
                if (-not $method.HasBody) {
                    continue
                }

                foreach ($instruction in $method.Body.Instructions) {
                    if ($instruction.OpCode.Code -ne [Mono.Cecil.Cil.Code]::Ldtoken -or
                        $null -eq $instruction.Operand -or
                        -not ($instruction.Operand -is [Mono.Cecil.FieldReference])) {
                        continue
                    }

                    $field = $null
                    try {
                        $field = $instruction.Operand.Resolve()
                    }
                    catch {
                        $field = $null
                    }
                    if ($null -eq $field -or
                        $null -eq $field.InitialValue -or
                        $field.InitialValue.Length -le 0 -or
                        $field.DeclaringType.Name -ne "<PrivateImplementationDetails>") {
                        continue
                    }

                    $fieldToken = $field.MetadataToken.ToInt32()
                    if ($privateDataFieldTokens.Add($fieldToken)) {
                        $fieldInfo = [PSCustomObject]@{
                            Field = $field
                            Name = $field.FullName
                            Token = $fieldToken
                            Size = $field.InitialValue.Length
                        }
                        if ($isMonoScriptMetadata) {
                            [void]$monoScriptPrivateDataFieldTokens.Add($fieldToken)
                            [void]$removedPrivateDataFields.Add($fieldInfo)
                        }
                        else {
                            [void]$removedLegacyPrivateDataFields.Add($fieldInfo)
                        }
                    }
                }
            }

            [void]$typesToRemove.Add($type)
        }

        if ($monoScriptMetadataTypeCount -ne 1) {
            throw "Expected exactly one Unity MonoScript metadata type, but found $monoScriptMetadataTypeCount."
        }
        if ($monoScriptMetadataTypeCount -eq 1 -and $monoScriptPrivateDataFieldTokens.Count -ne 2) {
            throw "Unity MonoScript metadata must reference exactly two private data fields, but found $($monoScriptPrivateDataFieldTokens.Count)."
        }

        $removedRootTokens = [System.Collections.Generic.HashSet[int]]::new()
        $removedRootNames = New-Object System.Collections.Generic.List[string]
        foreach ($type in $typesToRemove) {
            [void]$removedRootTokens.Add($type.MetadataToken.ToInt32())
            [void]$removedRootNames.Add(($type.FullName -replace '/', '+'))
        }
        $removedPrivateFieldNames = [System.Collections.Generic.HashSet[string]]::new(
            [StringComparer]::Ordinal)
        foreach ($fieldInfo in $removedPrivateDataFields.ToArray()) {
            [void]$removedPrivateFieldNames.Add([string]$fieldInfo.Name)
        }
        foreach ($fieldInfo in $removedLegacyPrivateDataFields.ToArray()) {
            [void]$removedPrivateFieldNames.Add([string]$fieldInfo.Name)
        }
        $removalContext = [PSCustomObject]@{
            Module = $assembly.MainModule
            RootTokens = $removedRootTokens
            RootNames = @($removedRootNames.ToArray())
            PrivateFieldNames = $removedPrivateFieldNames
        }
        Assert-CecilAssemblyDoesNotReferenceRemovedTypes `
            -Assembly $assembly `
            -RemovalContext $removalContext `
            -IgnoredRootTokens $removedRootTokens

        foreach ($fieldInfo in $removedPrivateDataFields) {
            [void]$fieldInfo.Field.DeclaringType.Fields.Remove($fieldInfo.Field)
        }
        foreach ($fieldInfo in $removedLegacyPrivateDataFields) {
            [void]$fieldInfo.Field.DeclaringType.Fields.Remove($fieldInfo.Field)
        }

        foreach ($type in $typesToRemove) {
            [void]$removedTypes.Add(($type.FullName -replace '/', '+'))
            if ($type.IsNested) {
                [void]$type.DeclaringType.NestedTypes.Remove($type)
            }
            else {
                [void]$assembly.MainModule.Types.Remove($type)
            }
        }

        if ($removedTypes.Count -gt 0 -or
            $removedPrivateDataFields.Count -gt 0 -or
            $removedLegacyPrivateDataFields.Count -gt 0) {
            $assembly.Write((ConvertTo-FullPath $tempPath))
            $wroteOutput = $true
        }
    }
    finally {
        $assembly.Dispose()
    }

    if ($wroteOutput -and (Test-Path -LiteralPath $tempPath)) {
        $sanitizedAssembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $tempPath))
        try {
            $emptyRootTokens = [System.Collections.Generic.HashSet[int]]::new()
            $sanitizedContext = [PSCustomObject]@{
                Module = $sanitizedAssembly.MainModule
                RootTokens = $emptyRootTokens
                RootNames = @($removalContext.RootNames)
                PrivateFieldNames = $removedPrivateFieldNames
            }
            Assert-CecilAssemblyDoesNotReferenceRemovedTypes `
                -Assembly $sanitizedAssembly `
                -RemovalContext $sanitizedContext `
                -IgnoredRootTokens $emptyRootTokens `
                -RunModuleReferenceSafetyNet

            $remainingPrivateFields = @(Get-CecilTypeDefinitions -Assembly $sanitizedAssembly |
                ForEach-Object { $_.Fields } |
                Where-Object { $removedPrivateFieldNames.Contains($_.FullName) })
            if ($remainingPrivateFields.Count -ne 0) {
                throw "Removed private data fields remained after Cecil write."
            }
        }
        finally {
            $sanitizedAssembly.Dispose()
        }
        Move-Item -LiteralPath $tempPath -Destination $Path -Force
    }

    return [PSCustomObject]@{
        RemovedTypeCount = $removedTypes.Count
        RemovedTypes = @($removedTypes.ToArray())
        RemovedPrivateDataFieldCount = $removedPrivateDataFields.Count
        RemovedPrivateDataFieldSizes = @($removedPrivateDataFields | ForEach-Object { [int]$_.Size })
        RemovedLegacyPrivateDataFieldCount = $removedLegacyPrivateDataFields.Count
        RemovedLegacyPrivateDataFieldSizes = @($removedLegacyPrivateDataFields | ForEach-Object { [int]$_.Size })
        UnityMonoScriptMetadataTypeCount = $monoScriptMetadataTypeCount
        ExternalReferenceValidation = "ComprehensiveCecilReferenceWalk"
        PostWriteReferenceValidation = $wroteOutput
    }
}

function Disable-StringHidingProbe {
    param([Parameter(Mandatory = $true)][string]$Path)

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $tempPath = "$Path.string-probe.tmp"
    if (Test-Path -LiteralPath $tempPath) {
        Remove-Item -LiteralPath $tempPath -Force
    }
    $neutralized = New-Object System.Collections.Generic.List[string]
    $wroteOutput = $false

    try {
        $targetTypeName = "EditorTools.AvatarRecovery.AvatarRecoveryEnvChecker"
        $targetMethodName = "TouchStringHidingProbe"
        $targetType = Get-CecilTypeDefinitions -Assembly $assembly |
            Where-Object { ($_.FullName -replace '/', '+') -eq $targetTypeName } |
            Select-Object -First 1
        if ($null -eq $targetType) {
            throw "String hiding probe owner type was not found: $targetTypeName"
        }

        $targetMethods = @($targetType.Methods | Where-Object {
            $_.Name -eq $targetMethodName -and
            $_.IsStatic -and
            $_.Parameters.Count -eq 0 -and
            $_.ReturnType.FullName -eq "System.Void"
        })
        if ($targetMethods.Count -ne 1) {
            throw "Expected exactly one string hiding probe method, but found $($targetMethods.Count)."
        }

        $method = $targetMethods[0]
        if (-not $method.HasBody -or $method.Body.ExceptionHandlers.Count -ne 0) {
            throw "String hiding probe does not have the expected simple method body."
        }

        $probeLiterals = @($method.Body.Instructions |
            Where-Object { $_.OpCode.Code -eq [Mono.Cecil.Cil.Code]::Ldstr } |
            ForEach-Object { [string]$_.Operand })
        if ($probeLiterals.Count -ne 1 -or $probeLiterals[0] -ne $StringHidingProbe) {
            throw "String hiding probe literal contract changed; refusing to remove possible runtime logic."
        }

        $methodReferences = @($method.Body.Instructions |
            Where-Object { $_.Operand -is [Mono.Cecil.MethodReference] } |
            ForEach-Object { "$($_.Operand.DeclaringType.FullName)|$($_.Operand.Name)" })
        $expectedMethodReferences = @(
            "System.DateTime|get_UtcNow",
            "System.DateTime|get_Ticks",
            "EditorTools.AvatarRecovery.Debug|Log"
        )
        $methodReferenceDifference = @(Compare-Object `
            -ReferenceObject $expectedMethodReferences `
            -DifferenceObject $methodReferences)
        $fieldReferences = @($method.Body.Instructions |
            Where-Object { $_.Operand -is [Mono.Cecil.FieldReference] })
        if ($methodReferenceDifference.Count -ne 0 -or
            $methodReferences.Count -ne $expectedMethodReferences.Count -or
            $fieldReferences.Count -ne 0) {
            throw "String hiding probe gained unexpected calls or field access; refusing to remove possible runtime logic."
        }

        $method.Body.ExceptionHandlers.Clear()
        $method.Body.Variables.Clear()
        $method.Body.Instructions.Clear()
        $method.Body.InitLocals = $false
        $method.Body.MaxStackSize = 1
        $method.Body.Instructions.Add(
            [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ret))
        [void]$neutralized.Add("$targetTypeName|$targetMethodName")

        $assembly.Write((ConvertTo-FullPath $tempPath))
        $wroteOutput = $true
    }
    finally {
        $assembly.Dispose()
    }

    if ($wroteOutput -and (Test-Path -LiteralPath $tempPath)) {
        Move-Item -LiteralPath $tempPath -Destination $Path -Force
    }

    return [PSCustomObject]@{
        NeutralizedMethodCount = $neutralized.Count
        NeutralizedMethods = @($neutralized.ToArray())
        ValidatedExpectedCanary = $true
    }
}

function Test-CecilAttribute {
    param(
        [Parameter(Mandatory = $true)][object]$Provider,
        [Parameter(Mandatory = $true)][string]$AttributeFullName
    )

    foreach ($attribute in $Provider.CustomAttributes) {
        if ($attribute.AttributeType.FullName -eq $AttributeFullName) {
            return $true
        }
    }

    return $false
}

function Test-AvatarRecoveryLogIsolation {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$ExpectedFacadeTypeName = ""
    )

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    try {
        $types = @(Get-CecilTypeDefinitions -Assembly $assembly)
        $problems = New-Object System.Collections.Generic.List[string]

        foreach ($typeReference in $assembly.MainModule.GetTypeReferences()) {
            if ($typeReference.FullName -eq "UnityEngine.ILogHandler") {
                [void]$problems.Add("ILogHandler type reference")
            }
        }

        foreach ($type in $types) {
            foreach ($interface in $type.Interfaces) {
                if ($interface.InterfaceType.FullName -eq "UnityEngine.ILogHandler") {
                    [void]$problems.Add("ILogHandler implementation: $($type.FullName)")
                }
            }
        }

        foreach ($reference in $assembly.MainModule.GetMemberReferences()) {
            if ($reference.DeclaringType.FullName -eq "UnityEngine.ILogHandler" -or
                ($reference.DeclaringType.FullName -eq "UnityEngine.ILogger" -and
                 $reference.Name -in @("get_logHandler", "set_logHandler"))) {
                [void]$problems.Add(
                    "global handler reference: $($reference.DeclaringType.FullName)|$($reference.Name)")
            }
        }

        $owners = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $directCallCount = 0
        foreach ($type in $types) {
            foreach ($method in $type.Methods) {
                if (-not $method.HasBody) {
                    continue
                }

                foreach ($instruction in $method.Body.Instructions) {
                    $reference = $instruction.Operand -as [Mono.Cecil.MethodReference]
                    if ($null -ne $reference -and
                        $reference.DeclaringType.FullName -eq "UnityEngine.Debug" -and
                        $reference.Name.StartsWith("Log", [StringComparison]::Ordinal)) {
                        [void]$owners.Add($type.FullName)
                        $directCallCount++
                    }
                }
            }
        }

        $ownerNames = @($owners)
        if ($ownerNames.Count -ne 1) {
            [void]$problems.Add(
                "UnityEngine.Debug.Log* direct owner count must be 1, " +
                "actual=$($ownerNames.Count): $($ownerNames -join ', ')")
        }
        else {
            $owner = $types |
                Where-Object { $_.FullName -ceq $ownerNames[0] } |
                Select-Object -First 1
            if (-not [string]::IsNullOrWhiteSpace($ExpectedFacadeTypeName) -and
                $owner.FullName -ne $ExpectedFacadeTypeName) {
                [void]$problems.Add("unexpected facade owner: $($owner.FullName)")
            }
            if ($owner.IsPublic -or
                $owner.IsNestedPublic -or
                -not $owner.IsAbstract -or
                -not $owner.IsSealed) {
                [void]$problems.Add(
                    "facade must remain an internal static type: $($owner.FullName)")
            }
            if (Test-CecilAttribute `
                    -Provider $owner `
                    -AttributeFullName "UnityEditor.InitializeOnLoadAttribute") {
                [void]$problems.Add(
                    "facade must not use InitializeOnLoad: $($owner.FullName)")
            }
        }

        if ($problems.Count -gt 0) {
            throw (
                "AvatarRecovery logging isolation failed." +
                [Environment]::NewLine +
                ($problems -join [Environment]::NewLine))
        }

        return [PSCustomObject]@{
            DirectUnityDebugOwner = $ownerNames[0]
            DirectUnityDebugCallCount = $directCallCount
        }
    }
    finally {
        $assembly.Dispose()
    }
}

function Test-CecilTypeIsUnitySerializedContract {
    param([Parameter(Mandatory = $true)][object]$Type)

    if ($Type.FullName -eq "<Module>" -or $Type.IsEnum -or $Type.IsInterface) {
        return $false
    }

    if (Test-CecilAttribute -Provider $Type -AttributeFullName "System.Runtime.CompilerServices.CompilerGeneratedAttribute") {
        return $false
    }

    if (-not $Type.IsSerializable -and
        -not (Test-CecilAttribute -Provider $Type -AttributeFullName "System.SerializableAttribute")) {
        return $false
    }

    $instanceFields = @($Type.Fields |
        Where-Object { -not $_.IsStatic -and -not [string]::IsNullOrWhiteSpace($_.Name) })

    return $instanceFields.Count -gt 0
}

function Get-UnitySerializedFieldContractTypes {
    param([Parameter(Mandatory = $true)][string]$Path)

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    try {
        $contractTypes = New-Object System.Collections.Generic.List[string]
        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            if (Test-CecilTypeIsUnitySerializedContract -Type $type) {
                [void]$contractTypes.Add($type.FullName)
            }
        }

        return @($contractTypes | Sort-Object -Unique)
    }
    finally {
        $assembly.Dispose()
    }
}

function Test-UnitySerializedFieldNameCollisions {
    param([Parameter(Mandatory = $true)][string]$Path)

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    try {
        $problems = New-Object System.Collections.Generic.List[string]
        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            if (-not (Test-CecilTypeIsUnitySerializedContract -Type $type)) {
                continue
            }

            $duplicateFields = @($type.Fields |
                Where-Object { -not $_.IsStatic -and -not [string]::IsNullOrWhiteSpace($_.Name) } |
                Group-Object -Property Name |
                Where-Object { $_.Count -gt 1 } |
                Sort-Object Name)

            foreach ($fieldGroup in $duplicateFields) {
                [void]$problems.Add("$($type.FullName): field '$($fieldGroup.Name)' が $($fieldGroup.Count) 回定義されています。")
            }
        }

        if ($problems.Count -gt 0) {
            $details = ($problems | Select-Object -First 40) -join [Environment]::NewLine
            throw "Unity JsonUtility/Serializable 型のフィールド名が保護後 DLL で重複しています。Unity シリアライズエラーを避けるため、Serializable DTO のフィールド名を rename 除外してください。$([Environment]::NewLine)$details"
        }
    }
    finally {
        $assembly.Dispose()
    }
}

function Repair-SystemPrivateCoreLibReference {
    param([Parameter(Mandatory = $true)][string]$Path)

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $changed = $false
    $tempPath = "$Path.tmp"
    $privateCoreLibReferenceCount = 0
    try {
        $module = $assembly.MainModule
        $mscorlibReference = $module.AssemblyReferences |
            Where-Object { $_.Name -eq "mscorlib" } |
            Select-Object -First 1
        if ($null -eq $mscorlibReference) {
            throw "mscorlib reference was not found in: $Path"
        }

        foreach ($typeReference in $module.GetTypeReferences()) {
            if ($typeReference.Scope -ne $null -and $typeReference.Scope.Name -eq "System.Private.CoreLib") {
                $typeReference.Scope = $mscorlibReference
                $changed = $true
            }
        }

        $privateCoreLibReferences = @($module.AssemblyReferences |
            Where-Object { $_.Name -eq "System.Private.CoreLib" })
        $privateCoreLibReferenceCount = $privateCoreLibReferences.Count
        foreach ($reference in $privateCoreLibReferences) {
            [void]$module.AssemblyReferences.Remove($reference)
            $changed = $true
        }

        $assembly.Write((ConvertTo-FullPath $tempPath))
    }
    finally {
        $assembly.Dispose()
    }

    Move-Item -LiteralPath $tempPath -Destination $Path -Force

    return $privateCoreLibReferenceCount
}

function Test-ForbiddenAssemblyReferences {
    param([Parameter(Mandatory = $true)][string]$Path)

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    try {
        $blocked = @($assembly.MainModule.AssemblyReferences |
            Where-Object { $_.Name -eq "System.Private.CoreLib" })
        if ($blocked.Count -gt 0) {
            throw "Unity 2022 で解決できない参照が残っています: System.Private.CoreLib"
        }
    }
    finally {
        $assembly.Dispose()
    }
}

function Test-UnityEditorWindowFieldNameCollisions {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][object]$Scan
    )

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    try {
        $typeMap = @{}
        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            $normalizedName = $type.FullName -replace '/', '+'
            if (-not $typeMap.ContainsKey($normalizedName)) {
                $typeMap[$normalizedName] = $type
            }
        }

        $problems = New-Object System.Collections.Generic.List[string]
        foreach ($typeName in @($Scan.EditorWindowTypes | Sort-Object -Unique)) {
            if (-not $typeMap.ContainsKey($typeName)) {
                [void]$problems.Add("${typeName}: protected DLL に型が見つかりません。")
                continue
            }

            $type = $typeMap[$typeName]
            $duplicateFields = @($type.Fields |
                Where-Object { -not [string]::IsNullOrWhiteSpace($_.Name) } |
                Group-Object -Property Name |
                Where-Object { $_.Count -gt 1 } |
                Sort-Object Name)

            foreach ($fieldGroup in $duplicateFields) {
                [void]$problems.Add("${typeName}: field '$($fieldGroup.Name)' が $($fieldGroup.Count) 回定義されています。")
            }
        }

        if ($problems.Count -gt 0) {
            $details = ($problems | Select-Object -First 40) -join [Environment]::NewLine
            throw "Unity EditorWindow のフィールド名が保護後 DLL で重複しています。Unity シリアライズ警告や Domain Reload 復元破損を避けるため、EditorWindow 型のフィールド名を rename 除外してください。$([Environment]::NewLine)$details"
        }
    }
    finally {
        $assembly.Dispose()
    }
}

function Get-ProtectionTargetRules {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Protection target allowlist was not found: $Path"
    }

    $rules = New-Object System.Collections.Generic.List[object]
    Get-Content -LiteralPath $Path |
        ForEach-Object {
            $line = $_.Trim()
            if ([string]::IsNullOrWhiteSpace($line) -or $line.StartsWith("#")) {
                return
            }

            $parts = $line.Split("|")
            if ($parts.Count -ne 2 -or
                [string]::IsNullOrWhiteSpace($parts[0]) -or
                [string]::IsNullOrWhiteSpace($parts[1])) {
                throw "Invalid protection target allowlist entry: $line"
            }

            [void]$rules.Add([PSCustomObject]@{
                Type = $parts[0].Trim()
                Method = $parts[1].Trim()
                Raw = $line
            })
        }

    return @($rules.ToArray())
}

function Test-ProtectionTargetRuleMatch {
    param(
        [Parameter(Mandatory = $true)]$Rule,
        [Parameter(Mandatory = $true)][string]$TypeName,
        [Parameter(Mandatory = $true)][string]$MethodName
    )

    $typeMatches = if ($Rule.Type.Contains("*")) {
        $TypeName -like $Rule.Type
    } else {
        [string]::Equals($TypeName, $Rule.Type, [StringComparison]::Ordinal)
    }

    if (-not $typeMatches) {
        return $false
    }

    if ($Rule.Method.Contains("*")) {
        return $MethodName -like $Rule.Method
    }

    return [string]::Equals($MethodName, $Rule.Method, [StringComparison]::Ordinal)
}

function Test-CecilMethodIsInjectable {
    param([Parameter(Mandatory = $true)]$Method)

    if (-not $Method.HasBody) {
        return $false
    }
    if ($Method.IsConstructor -or $Method.IsAbstract -or $Method.IsPInvokeImpl) {
        return $false
    }
    if ($Method.Body.Instructions.Count -eq 0) {
        return $false
    }

    return $true
}

function Assert-ProtectionPassCoverage {
    param(
        [Parameter(Mandatory = $true)][string]$PassName,
        [Parameter(Mandatory = $true)][object[]]$Rules,
        [Parameter(Mandatory = $true)]$MatchedRules,
        [Parameter(Mandatory = $true)]$Skipped
    )

    $unmatchedRules = @(
        $Rules |
            Where-Object { -not $MatchedRules.Contains([string]$_.Raw) } |
            ForEach-Object { [string]$_.Raw }
    )
    if ($unmatchedRules.Count -gt 0) {
        throw "$PassName target rules did not match compiled methods:`n$($unmatchedRules -join "`n")"
    }

    if ($Skipped.Count -gt 0) {
        $firstSkipped = $Skipped[0]
        throw "$PassName skipped a protected method: $($firstSkipped.Method) ($($firstSkipped.Reason))"
    }
}

function Inject-RuntimeIntegrityGuardCalls {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$TargetListPath
    )

    if (-not $EnableInProcessRuntimeIntegrityGuard -or $DisableRuntimeIntegrityGuard) {
        return [PSCustomObject]@{
            Enabled = $false
            InjectedMethodCount = 0
            Skipped = @()
            Reason = if (-not $EnableInProcessRuntimeIntegrityGuard) { "ExternalSidecarOnly" } else { "DisabledBySwitch" }
        }
    }

    Ensure-MonoCecilLoaded
    $rules = Get-ProtectionTargetRules -Path $TargetListPath
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $changed = $false
    $tempPath = "$Path.runtime-integrity.tmp"
    $injected = New-Object System.Collections.Generic.List[string]
    $skipped = New-Object System.Collections.Generic.List[object]
    $matchedRules = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)

    try {
        $module = $assembly.MainModule
        $guardType = Get-CecilTypeDefinitions -Assembly $assembly |
            Where-Object { ($_.FullName -replace '/', '+') -eq $RuntimeIntegrityGuardTypeName } |
            Select-Object -First 1
        if ($null -eq $guardType) {
            throw "Runtime integrity guard type was not found in compiled DLL. Rebuild without -SkipUnityCompile: $RuntimeIntegrityGuardTypeName"
        }

        $guardMethod = $guardType.Methods |
            Where-Object { $_.Name -eq $RuntimeIntegrityGuardMethodName -and $_.Parameters.Count -eq 0 } |
            Select-Object -First 1
        if ($null -eq $guardMethod) {
            throw "Runtime integrity guard method was not found: $RuntimeIntegrityGuardTypeName.$RuntimeIntegrityGuardMethodName"
        }

        $guardReference = $module.ImportReference($guardMethod)
        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            $typeName = $type.FullName -replace '/', '+'
            foreach ($method in $type.Methods) {
                $matched = $false
                foreach ($rule in $rules) {
                    if (Test-ProtectionTargetRuleMatch -Rule $rule -TypeName $typeName -MethodName $method.Name) {
                        $matched = $true
                        [void]$matchedRules.Add([string]$rule.Raw)
                    }
                }
                if (-not $matched) {
                    continue
                }

                $methodKey = "$typeName|$($method.Name)"
                if (-not (Test-CecilMethodIsInjectable -Method $method)) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "NotInjectable"
                    })
                    continue
                }

                $alreadyInjected = $false
                foreach ($instruction in $method.Body.Instructions) {
                    if ($instruction.OpCode.Code -eq [Mono.Cecil.Cil.Code]::Call -and
                        $instruction.Operand -ne $null -and
                        $instruction.Operand.FullName -eq $guardReference.FullName) {
                        $alreadyInjected = $true
                        break
                    }
                }
                if ($alreadyInjected) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "AlreadyInjected"
                    })
                    continue
                }

                $processor = $method.Body.GetILProcessor()
                $first = $method.Body.Instructions[0]
                $processor.InsertBefore(
                    $first,
                    [Mono.Cecil.Cil.Instruction]::Create(
                        [Mono.Cecil.Cil.OpCodes]::Call,
                        $guardReference))
                [void](Expand-CecilShortBranches -Method $method)
                $method.Body.MaxStackSize = [Math]::Max($method.Body.MaxStackSize, 1)
                [void]$injected.Add($methodKey)
                $changed = $true
            }
        }

        Assert-ProtectionPassCoverage `
            -PassName "Runtime integrity injection" `
            -Rules $rules `
            -MatchedRules $matchedRules `
            -Skipped $skipped

        if ($changed) {
            $assembly.Write((ConvertTo-FullPath $tempPath))
        }
    }
    finally {
        $assembly.Dispose()
    }

    if ($changed) {
        Move-Item -LiteralPath $tempPath -Destination $Path -Force
    }

    return [PSCustomObject]@{
        Enabled = $true
        TargetRuleCount = $rules.Count
        InjectedMethodCount = $injected.Count
        InjectedMethods = @($injected.ToArray())
        Skipped = @($skipped.ToArray())
    }
}

function Inject-AntiDebugChecks {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$TargetListPath
    )

    if (-not $EnableAntiDebugInjection -or $DisableAntiDebug) {
        return [PSCustomObject]@{
            Enabled = $false
            InjectedMethodCount = 0
            Skipped = @()
            Reason = if (-not $EnableAntiDebugInjection) { "RemovedIneffectiveDebuggerCheck" } else { "DisabledBySwitch" }
        }
    }

    Ensure-MonoCecilLoaded
    $rules = Get-ProtectionTargetRules -Path $TargetListPath
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $changed = $false
    $tempPath = "$Path.anti-debug.tmp"
    $injected = New-Object System.Collections.Generic.List[string]
    $skipped = New-Object System.Collections.Generic.List[object]
    $matchedRules = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)

    try {
        $module = $assembly.MainModule
        $isAttachedGetter = $module.ImportReference([System.Diagnostics.Debugger].GetProperty("IsAttached").GetGetMethod())
        $invalidOperationCtor = $module.ImportReference([InvalidOperationException].GetConstructor([System.Type]::EmptyTypes))

        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            $typeName = $type.FullName -replace '/', '+'
            foreach ($method in $type.Methods) {
                $matched = $false
                foreach ($rule in $rules) {
                    if (Test-ProtectionTargetRuleMatch -Rule $rule -TypeName $typeName -MethodName $method.Name) {
                        $matched = $true
                        [void]$matchedRules.Add([string]$rule.Raw)
                    }
                }
                if (-not $matched) {
                    continue
                }

                $methodKey = "$typeName|$($method.Name)"
                if (-not (Test-CecilMethodIsInjectable -Method $method)) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "NotInjectable"
                    })
                    continue
                }

                $alreadyInjected = $false
                foreach ($instruction in $method.Body.Instructions) {
                    if ($instruction.OpCode.Code -eq [Mono.Cecil.Cil.Code]::Call -and
                        $null -ne $instruction.Operand -and
                        $instruction.Operand.ToString().Contains("System.Diagnostics.Debugger::get_IsAttached")) {
                        $alreadyInjected = $true
                        break
                    }
                }
                if ($alreadyInjected) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "AlreadyInjected"
                    })
                    continue
                }

                $processor = $method.Body.GetILProcessor()
                $first = $method.Body.Instructions[0]
                $skipLabel = [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Nop)

                $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Call, $isAttachedGetter))
                $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Brfalse, $skipLabel))
                $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Newobj, $invalidOperationCtor))
                $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Throw))
                $processor.InsertBefore($first, $skipLabel)

                [void](Expand-CecilShortBranches -Method $method)
                $method.Body.MaxStackSize = [Math]::Max($method.Body.MaxStackSize, 2)
                [void]$injected.Add($methodKey)
                $changed = $true
            }
        }

        Assert-ProtectionPassCoverage `
            -PassName "Anti-debug injection" `
            -Rules $rules `
            -MatchedRules $matchedRules `
            -Skipped $skipped

        if ($changed) {
            $assembly.Write((ConvertTo-FullPath $tempPath))
        }
    }
    finally {
        $assembly.Dispose()
    }

    if ($changed) {
        Move-Item -LiteralPath $tempPath -Destination $Path -Force
    }

    return [PSCustomObject]@{
        Enabled = $true
        TargetRuleCount = $rules.Count
        InjectedMethodCount = $injected.Count
        InjectedMethods = @($injected.ToArray())
        Skipped = @($skipped.ToArray())
    }
}

function Invoke-CecilControlFlowObfuscation {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$TargetListPath
    )

    if ($DisableCecilControlFlowObfuscation) {
        return [PSCustomObject]@{
            Enabled = $false
            ObfuscatedMethodCount = 0
            Skipped = @()
            Reason = "DisabledBySwitch"
        }
    }

    Ensure-MonoCecilLoaded
    $rules = Get-ProtectionTargetRules -Path $TargetListPath
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $changed = $false
    $tempPath = "$Path.control-flow.tmp"
    $obfuscated = New-Object System.Collections.Generic.List[object]
    $skipped = New-Object System.Collections.Generic.List[object]
    $matchedRules = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)

    try {
        $module = $assembly.MainModule
        $processorCountGetter = $module.ImportReference([Environment].GetProperty("ProcessorCount").GetGetMethod())
        $tickCountGetter = $module.ImportReference([Environment].GetProperty("TickCount").GetGetMethod())
        $threadIdGetter = $module.ImportReference([Environment].GetProperty("CurrentManagedThreadId").GetGetMethod())
        $invalidOperationCtor = $module.ImportReference([InvalidOperationException].GetConstructor([System.Type]::EmptyTypes))
        $predicatePatterns = @(
            "ProcessorCountLtZero",
            "TickCountEqMinValueAndProcessorCountLtZero",
            "ProcessorCountMulZeroNeZero",
            "ThreadIdLtZero"
        )
        $seedBytes = [byte[]]::new(4)
        $rngProvider = [System.Security.Cryptography.RandomNumberGenerator]::Create()
        try {
            $rngProvider.GetBytes($seedBytes)
        }
        finally {
            $rngProvider.Dispose()
        }
        $rng = [System.Random]::new([BitConverter]::ToInt32($seedBytes, 0))

        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            $typeName = $type.FullName -replace '/', '+'
            foreach ($method in $type.Methods) {
                $matched = $false
                foreach ($rule in $rules) {
                    if (Test-ProtectionTargetRuleMatch -Rule $rule -TypeName $typeName -MethodName $method.Name) {
                        $matched = $true
                        [void]$matchedRules.Add([string]$rule.Raw)
                    }
                }
                if (-not $matched) {
                    continue
                }

                $methodKey = "$typeName|$($method.Name)"
                if (-not (Test-CecilMethodIsInjectable -Method $method)) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "NotInjectable"
                    })
                    continue
                }
                if ($method.Body.ExceptionHandlers.Count -gt 0) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "HasExceptionHandlers"
                    })
                    continue
                }

                $processor = $method.Body.GetILProcessor()
                $first = $method.Body.Instructions[0]
                $pattern = $predicatePatterns[$rng.Next($predicatePatterns.Count)]
                $stateStart = [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Nop)
                $throwNew = [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Newobj, $invalidOperationCtor)
                $throwInstruction = [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Throw)
                $deadLabel1 = [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Br, $throwNew)
                $deadLabel2 = [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Br, $throwNew)
                $switchTargets = [Mono.Cecil.Cil.Instruction[]]@($first, $deadLabel1, $deadLabel2)

                switch ($pattern) {
                    "ProcessorCountLtZero" {
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Call, $processorCountGetter))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4_0))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Clt))
                    }
                    "TickCountEqMinValueAndProcessorCountLtZero" {
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Call, $tickCountGetter))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4, [int]::MinValue))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ceq))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Call, $processorCountGetter))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4_0))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Clt))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::And))
                    }
                    "ProcessorCountMulZeroNeZero" {
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Call, $processorCountGetter))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4_0))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Mul))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4_0))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ceq))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4_0))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ceq))
                    }
                    "ThreadIdLtZero" {
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Call, $threadIdGetter))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4_0))
                        $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Clt))
                    }
                    default {
                        throw "Unknown control-flow predicate pattern: $pattern"
                    }
                }
                $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Brfalse, $stateStart))
                $processor.InsertBefore($first, $throwNew)
                $processor.InsertBefore($first, $throwInstruction)
                $processor.InsertBefore($first, $stateStart)
                $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4_0))
                $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Switch, $switchTargets))
                $processor.InsertBefore($first, [Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Br, $first))
                $processor.InsertBefore($first, $deadLabel1)
                $processor.InsertBefore($first, $deadLabel2)

                [void](Expand-CecilShortBranches -Method $method)
                $method.Body.MaxStackSize = [Math]::Max($method.Body.MaxStackSize, 3)
                [void]$obfuscated.Add([PSCustomObject]@{
                    Method = $methodKey
                    PredicatePattern = $pattern
                })
                $changed = $true
            }
        }

        Assert-ProtectionPassCoverage `
            -PassName "Control-flow obfuscation" `
            -Rules $rules `
            -MatchedRules $matchedRules `
            -Skipped $skipped

        if ($changed) {
            $assembly.Write((ConvertTo-FullPath $tempPath))
        }
    }
    finally {
        $assembly.Dispose()
    }

    if ($changed) {
        Move-Item -LiteralPath $tempPath -Destination $Path -Force
    }

    return [PSCustomObject]@{
        Enabled = $true
        TargetRuleCount = $rules.Count
        ObfuscatedMethodCount = $obfuscated.Count
        ObfuscatedMethods = @($obfuscated.ToArray())
        Skipped = @($skipped.ToArray())
    }
}

function ConvertTo-EncryptedStringBytes {
    param(
        [Parameter(Mandatory = $true)][string]$Value,
        [Parameter(Mandatory = $true)][byte[]]$Key
    )

    $plainBytes = [System.Text.Encoding]::UTF8.GetBytes($Value)
    $encrypted = [byte[]]::new($plainBytes.Length)
    for ($i = 0; $i -lt $plainBytes.Length; $i++) {
        $encrypted[$i] = (($plainBytes[$i] + ($i -band 0xFF)) -band 0xFF) -bxor $Key[$i % $Key.Length]
    }

    return $encrypted
}

function Get-ObfuscarMappedStringEncryptionTargets {
    param(
        [Parameter(Mandatory = $true)][string]$MappingPath,
        [Parameter(Mandatory = $true)][object[]]$Rules
    )

    $targets = New-Object System.Collections.Generic.List[object]
    if ([string]::IsNullOrWhiteSpace($MappingPath) -or -not (Test-Path -LiteralPath $MappingPath)) {
        return @($targets.ToArray())
    }

    $mappingLines = @(Get-Content -LiteralPath $MappingPath)
    $typeMappings = @{}
    foreach ($line in $mappingLines) {
        $typeMatch = [regex]::Match($line, '^\[[^\]]+\](?<Original>[^ ]+) -> \[[^\]]+\](?<Obfuscated>[^ ]+)$')
        if ($typeMatch.Success) {
            $typeMappings[$typeMatch.Groups["Original"].Value] =
                $typeMatch.Groups["Obfuscated"].Value
        }
    }

    $currentOriginalType = ""
    $currentObfuscatedType = ""
    foreach ($line in $mappingLines) {
        $typeMatch = [regex]::Match($line, '^\[[^\]]+\](?<Original>[^ ]+) -> \[[^\]]+\](?<Obfuscated>[^ ]+)$')
        if ($typeMatch.Success) {
            $currentOriginalType = $typeMatch.Groups["Original"].Value -replace '/', '+'
            $currentObfuscatedType = $typeMatch.Groups["Obfuscated"].Value -replace '/', '+'
            continue
        }

        if ([string]::IsNullOrWhiteSpace($currentOriginalType) -or [string]::IsNullOrWhiteSpace($currentObfuscatedType)) {
            continue
        }

        $methodMatch = [regex]::Match(
            $line,
            '^\s+\[[^\]]+\](?<OriginalType>[^:]+)::(?<OriginalMethod>[^\[]+)\[(?<ParameterCount>\d+)\]\(\s*(?<Parameters>.*?)\s*\)\s* -> (?<ObfuscatedMethod>\S+)$')
        if (-not $methodMatch.Success) {
            continue
        }

        $originalType = $methodMatch.Groups["OriginalType"].Value -replace '/', '+'
        $originalMethod = $methodMatch.Groups["OriginalMethod"].Value
        $parameterSignature = [regex]::Replace(
            $methodMatch.Groups["Parameters"].Value,
            '\[[^\]]+\]',
            '')
        $typeMappingEntries = @(
            $typeMappings.GetEnumerator() |
                Sort-Object { ([string]$_.Key).Length } -Descending
        )
        foreach ($typeMappingEntry in $typeMappingEntries) {
            $parameterSignature = $parameterSignature.Replace(
                [string]$typeMappingEntry.Key,
                [string]$typeMappingEntry.Value)
        }
        $parameterSignature = $parameterSignature -replace '\s+', ''

        foreach ($rule in $Rules) {
            if (Test-ProtectionTargetRuleMatch -Rule $rule -TypeName $originalType -MethodName $originalMethod) {
                [void]$targets.Add([PSCustomObject]@{
                    Type = $currentObfuscatedType
                    Method = $methodMatch.Groups["ObfuscatedMethod"].Value
                    ParameterCount = [int]$methodMatch.Groups["ParameterCount"].Value
                    ParameterSignature = $parameterSignature
                    Original = "$originalType|$originalMethod"
                })
                break
            }
        }
    }

    return @($targets.ToArray())
}

function Expand-CecilShortBranches {
    param(
        [Parameter(Mandatory = $true)][object]$Method
    )

    if ($null -eq $Method.Body -or $Method.Body.Instructions.Count -le 0) {
        return 0
    }

    $expanded = 0
    foreach ($instruction in $Method.Body.Instructions) {
        $code = $instruction.OpCode.Code
        if ($code -eq [Mono.Cecil.Cil.Code]::Br_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Br
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Brfalse_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Brfalse
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Brtrue_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Brtrue
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Beq_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Beq
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Bge_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Bge
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Bge_Un_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Bge_Un
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Bgt_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Bgt
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Bgt_Un_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Bgt_Un
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Ble_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Ble
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Ble_Un_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Ble_Un
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Blt_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Blt
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Blt_Un_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Blt_Un
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Bne_Un_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Bne_Un
            $expanded++
        }
        elseif ($code -eq [Mono.Cecil.Cil.Code]::Leave_S) {
            $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Leave
            $expanded++
        }
    }

    return $expanded
}

function Invoke-CecilStringEncryption {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$TargetListPath,
        [Parameter(Mandatory = $true)][object]$SourceReport,
        [AllowNull()][string]$MappingPath = ""
    )

    if (-not $EnableCecilStringEncryption -or $DisableCecilStringEncryption) {
        return [PSCustomObject]@{
            Enabled = $false
            EncryptedStringCount = 0
            Skipped = @()
            Reason = if (-not $EnableCecilStringEncryption) { "RetiredIneffectiveLocalEncryption" } else { "DisabledBySwitch" }
        }
    }
    if ($null -eq $script:StringEncryptionKeyBytes -or $script:StringEncryptionKeyBytes.Length -eq 0) {
        throw "String encryption key was not initialized."
    }

    Ensure-MonoCecilLoaded
    $rules = Get-ProtectionTargetRules -Path $TargetListPath
    $mappedTargets = Get-ObfuscarMappedStringEncryptionTargets -MappingPath $MappingPath -Rules $rules
    if (-not [string]::IsNullOrWhiteSpace($MappingPath) -and
        (Test-Path -LiteralPath $MappingPath) -and
        $rules.Count -gt 0 -and
        $mappedTargets.Count -eq 0) {
        throw "String encryption mapping produced no targets from allowlist: $MappingPath"
    }
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $changed = $false
    $tempPath = "$Path.string-encryption.tmp"
    $encryptedMethods = New-Object System.Collections.Generic.List[object]
    $skipped = New-Object System.Collections.Generic.List[object]
    $matchedRules = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)

    foreach ($target in $mappedTargets) {
        $targetParts = ([string]$target.Original).Split("|")
        if ($targetParts.Count -ne 2) {
            continue
        }

        foreach ($rule in $rules) {
            if (Test-ProtectionTargetRuleMatch `
                    -Rule $rule `
                    -TypeName $targetParts[0] `
                    -MethodName $targetParts[1]) {
                [void]$matchedRules.Add([string]$rule.Raw)
            }
        }
    }

    try {
        $module = $assembly.MainModule
        $decryptorType = Get-CecilTypeDefinitions -Assembly $assembly |
            Where-Object { ($_.FullName -replace '/', '+') -eq $StringDecryptorTypeName } |
            Select-Object -First 1
        if ($null -eq $decryptorType) {
            throw "String decryptor type was not found in compiled DLL: $StringDecryptorTypeName"
        }

        $decryptorByteArrayMethod = $decryptorType.Methods |
            Where-Object {
                $_.Name -eq $StringDecryptorMethodName -and
                $_.Parameters.Count -eq 1 -and
                $_.Parameters[0].ParameterType.FullName -eq "System.Byte[]"
            } |
            Select-Object -First 1
        if ($null -eq $decryptorByteArrayMethod) {
            throw "String decryptor byte-array method was not found: $StringDecryptorTypeName.$StringDecryptorMethodName"
        }

        $decryptorBlobMethod = $decryptorType.Methods |
            Where-Object {
                $_.Name -eq $StringDecryptorMethodName -and
                $_.Parameters.Count -eq 1 -and
                $_.Parameters[0].ParameterType.FullName -eq "System.String"
            } |
            Select-Object -First 1
        if ($null -eq $decryptorBlobMethod) {
            throw "String decryptor blob method was not found: $StringDecryptorTypeName.$StringDecryptorMethodName"
        }

        $decryptorByteArrayReference = $module.ImportReference($decryptorByteArrayMethod)
        $decryptorBlobReference = $module.ImportReference($decryptorBlobMethod)
        $byteTypeReference = $module.TypeSystem.Byte
        $inlineByteArrayStringCount = 0
        $encodedBlobStringCount = 0
        $expandedShortBranchCount = 0

        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            $typeName = $type.FullName -replace '/', '+'
            foreach ($method in $type.Methods) {
                $matched = $false
                $matchedOriginal = "$typeName|$($method.Name)"
                if ($mappedTargets.Count -gt 0) {
                    foreach ($target in $mappedTargets) {
                        $methodParameterSignature = @(
                            $method.Parameters |
                                ForEach-Object { [string]$_.ParameterType.FullName }
                        ) -join ','
                        if ([string]::Equals($typeName, $target.Type, [StringComparison]::Ordinal) -and
                            [string]::Equals($method.Name, $target.Method, [StringComparison]::Ordinal) -and
                            $method.Parameters.Count -eq $target.ParameterCount -and
                            [string]::Equals(
                                $methodParameterSignature,
                                $target.ParameterSignature,
                                [StringComparison]::Ordinal)) {
                            $matched = $true
                            $matchedOriginal = $target.Original
                            break
                        }
                    }
                }
                else {
                    foreach ($rule in $rules) {
                        if (Test-ProtectionTargetRuleMatch -Rule $rule -TypeName $typeName -MethodName $method.Name) {
                            $matched = $true
                            [void]$matchedRules.Add([string]$rule.Raw)
                        }
                    }
                }
                if (-not $matched) {
                    continue
                }

                $methodKey = "$typeName|$($method.Name)"
                if (-not (Test-CecilMethodIsInjectable -Method $method)) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "NotInjectable"
                    })
                    continue
                }

                $alreadyEncrypted = $false
                foreach ($instruction in $method.Body.Instructions) {
                    if ($instruction.OpCode.Code -eq [Mono.Cecil.Cil.Code]::Call -and
                        $null -ne $instruction.Operand -and
                        ($instruction.Operand.FullName -eq $decryptorByteArrayReference.FullName -or
                            $instruction.Operand.FullName -eq $decryptorBlobReference.FullName)) {
                        $alreadyEncrypted = $true
                        break
                    }
                }
                if ($alreadyEncrypted) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "AlreadyEncrypted"
                    })
                    continue
                }

                $ldstrInstructions = @(
                    $method.Body.Instructions |
                        Where-Object {
                            $_.OpCode.Code -eq [Mono.Cecil.Cil.Code]::Ldstr -and
                            $null -ne $_.Operand -and
                            -not [string]::IsNullOrEmpty([string]$_.Operand)
                        }
                )
                if ($ldstrInstructions.Count -eq 0) {
                    [void]$skipped.Add([PSCustomObject]@{
                        Method = $methodKey
                        Reason = "NoStringLiterals"
                    })
                    continue
                }

                $processor = $method.Body.GetILProcessor()
                $encryptedStringCount = 0
                $methodInlineByteArrayStringCount = 0
                $methodEncodedBlobStringCount = 0
                foreach ($instruction in $ldstrInstructions) {
                    $plainText = [string]$instruction.Operand
                    $encryptedBytes = ConvertTo-EncryptedStringBytes -Value $plainText -Key $script:StringEncryptionKeyBytes
                    if ($encryptedBytes.Length -eq 0) {
                        continue
                    }

                    $cursor = $instruction
                    $tail = New-Object System.Collections.Generic.List[object]
                    if ($encryptedBytes.Length -gt $StringEncryptionInlineByteArrayThreshold) {
                        $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Ldstr
                        $instruction.Operand = "$StringEncryptionBlobPrefix$([Convert]::ToBase64String($encryptedBytes))"
                        [void]$tail.Add([Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Call, $decryptorBlobReference))
                        $encodedBlobStringCount++
                        $methodEncodedBlobStringCount++
                    }
                    else {
                        $instruction.OpCode = [Mono.Cecil.Cil.OpCodes]::Ldc_I4
                        $instruction.Operand = [int]$encryptedBytes.Length
                        [void]$tail.Add([Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Newarr, $byteTypeReference))
                        for ($i = 0; $i -lt $encryptedBytes.Length; $i++) {
                            [void]$tail.Add([Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Dup))
                            [void]$tail.Add([Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4, [int]$i))
                            [void]$tail.Add([Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Ldc_I4, [int]$encryptedBytes[$i]))
                            [void]$tail.Add([Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Stelem_I1))
                        }
                        [void]$tail.Add([Mono.Cecil.Cil.Instruction]::Create([Mono.Cecil.Cil.OpCodes]::Call, $decryptorByteArrayReference))
                        $inlineByteArrayStringCount++
                        $methodInlineByteArrayStringCount++
                    }

                    foreach ($newInstruction in $tail) {
                        $processor.InsertAfter($cursor, $newInstruction)
                        $cursor = $newInstruction
                    }

                    $encryptedStringCount++
                }

                if ($encryptedStringCount -gt 0) {
                    $methodExpandedShortBranchCount = Expand-CecilShortBranches -Method $method
                    $expandedShortBranchCount += $methodExpandedShortBranchCount
                    $method.Body.MaxStackSize = [Math]::Max($method.Body.MaxStackSize, 4)
                    [void]$encryptedMethods.Add([PSCustomObject]@{
                        Method = $methodKey
                        OriginalMethod = $matchedOriginal
                        EncryptedStringCount = $encryptedStringCount
                        InlineByteArrayStringCount = $methodInlineByteArrayStringCount
                        EncodedBlobStringCount = $methodEncodedBlobStringCount
                        ExpandedShortBranchCount = $methodExpandedShortBranchCount
                    })
                    $changed = $true
                }
            }
        }

        Assert-ProtectionPassCoverage `
            -PassName "String encryption" `
            -Rules $rules `
            -MatchedRules $matchedRules `
            -Skipped $skipped

        if ($changed) {
            $assembly.Write((ConvertTo-FullPath $tempPath))
        }
    }
    finally {
        $assembly.Dispose()
    }

    if ($changed) {
        Move-Item -LiteralPath $tempPath -Destination $Path -Force
    }

    $totalCount = 0
    foreach ($entry in $encryptedMethods) {
        $totalCount += [int]$entry.EncryptedStringCount
    }

    return [PSCustomObject]@{
        Enabled = $true
        TargetRuleCount = $rules.Count
        MappedTargetCount = $mappedTargets.Count
        EncryptedMethodCount = $encryptedMethods.Count
        EncryptedStringCount = $totalCount
        InlineByteArrayThreshold = $StringEncryptionInlineByteArrayThreshold
        InlineByteArrayStringCount = $inlineByteArrayStringCount
        EncodedBlobStringCount = $encodedBlobStringCount
        ExpandedShortBranchCount = $expandedShortBranchCount
        EncryptedBlobPrefix = $StringEncryptionBlobPrefix
        Source = $SourceReport
        EncryptedMethods = @($encryptedMethods.ToArray())
        Skipped = @($skipped.ToArray())
    }
}

function Invoke-CecilAntiDecompile {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$TargetListPath
    )

    if ($DisableAntiDecompile) {
        return [PSCustomObject]@{
            Enabled = $false
            ProcessedTypeCount = 0
            Reason = "DisabledBySwitch"
        }
    }

    Ensure-MonoCecilLoaded
    $rules = Get-ProtectionTargetRules -Path $TargetListPath
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $changed = $false
    $tempPath = "$Path.anti-decompile.tmp"
    $processed = New-Object System.Collections.Generic.List[string]
    $processedMethods = New-Object System.Collections.Generic.List[string]
    $skipped = New-Object System.Collections.Generic.List[object]
    $matchedRules = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $adjustedMethodCount = 0

    try {
        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            $typeName = $type.FullName -replace '/', '+'
            $methodCountForType = 0
            foreach ($method in $type.Methods) {
                if (-not $method.HasBody -or
                    $method.Body.Instructions.Count -eq 0) {
                    continue
                }

                $methodMatched = $false
                foreach ($rule in $rules) {
                    if (Test-ProtectionTargetRuleMatch -Rule $rule -TypeName $typeName -MethodName $method.Name) {
                        $methodMatched = $true
                        [void]$matchedRules.Add([string]$rule.Raw)
                    }
                }
                if (-not $methodMatched) {
                    continue
                }

                $methodKey = "$typeName|$($method.Name)"
                $method.Body.MaxStackSize = [Math]::Min([Math]::Max($method.Body.MaxStackSize + 2, 4), 16)
                $methodCountForType++
                $adjustedMethodCount++
                [void]$processedMethods.Add($methodKey)
            }

            if ($methodCountForType -gt 0) {
                [void]$processed.Add($typeName)
                $changed = $true
            }
        }

        $unmatchedRules = @(
            $rules |
                Where-Object { -not $matchedRules.Contains([string]$_.Raw) } |
                ForEach-Object { [string]$_.Raw }
        )
        if ($unmatchedRules.Count -gt 0) {
            throw "Anti-decompile target rules did not match compiled methods:`n$($unmatchedRules -join "`n")"
        }
        if ($skipped.Count -gt 0) {
            throw "Anti-decompile skipped a protected method: $($skipped[0].Method) ($($skipped[0].Reason))"
        }

        if ($changed) {
            $assembly.Write((ConvertTo-FullPath $tempPath))
        }
    }
    finally {
        $assembly.Dispose()
    }

    if ($changed) {
        Move-Item -LiteralPath $tempPath -Destination $Path -Force
    }

    return [PSCustomObject]@{
        Enabled = $true
        TargetRuleCount = $rules.Count
        ProcessedTypeCount = $processed.Count
        AdjustedMethodCount = $adjustedMethodCount
        ProcessedTypes = @($processed.ToArray())
        ProcessedMethods = @($processedMethods.ToArray())
        Skipped = @($skipped.ToArray())
    }
}

function Invoke-CecilBranchSanitization {
    param(
        [Parameter(Mandatory = $true)][string]$Path
    )

    Ensure-MonoCecilLoaded
    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $tempPath = "$Path.branch-sanitize.tmp"
    $totalExpanded = 0
    $sanitizedMethodCount = 0
    $invalidTargets = New-Object System.Collections.Generic.List[string]

    try {
        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            $typeName = $type.FullName -replace '/', '+'
            foreach ($method in $type.Methods) {
                if (-not $method.HasBody -or $method.Body.Instructions.Count -eq 0) {
                    continue
                }

                $expanded = Expand-CecilShortBranches -Method $method
                if ($expanded -gt 0) {
                    $totalExpanded += $expanded
                    $sanitizedMethodCount++
                }

                $instructionOffsets = [System.Collections.Generic.HashSet[int]]::new()
                foreach ($instr in $method.Body.Instructions) {
                    [void]$instructionOffsets.Add($instr.Offset)
                }

                foreach ($instr in $method.Body.Instructions) {
                    $flow = $instr.OpCode.FlowControl
                    if ($flow -ne [Mono.Cecil.Cil.FlowControl]::Branch -and
                        $flow -ne [Mono.Cecil.Cil.FlowControl]::Cond_Branch) {
                        continue
                    }

                    if ($instr.OpCode.Code -eq [Mono.Cecil.Cil.Code]::Switch) {
                        $targets = $instr.Operand
                        for ($i = 0; $i -lt $targets.Length; $i++) {
                            if (-not $instructionOffsets.Contains($targets[$i].Offset)) {
                                [void]$invalidTargets.Add("$typeName|$($method.Name) IL_$($instr.Offset.ToString('x4')) switch[$i] -> IL_$($targets[$i].Offset.ToString('x4'))")
                            }
                        }
                    }
                    else {
                        $target = $instr.Operand
                        if ($null -eq $target -or -not $instructionOffsets.Contains($target.Offset)) {
                            $targetOffset = if ($null -ne $target) { "IL_$($target.Offset.ToString('x4'))" } else { "null" }
                            [void]$invalidTargets.Add("$typeName|$($method.Name) IL_$($instr.Offset.ToString('x4')) $($instr.OpCode.Name) -> $targetOffset")
                        }
                    }
                }
            }
        }

        if ($invalidTargets.Count -gt 0) {
            throw "IL branch target validation failed ($($invalidTargets.Count) invalid targets):`n$($invalidTargets -join "`n")"
        }

        if ($totalExpanded -gt 0) {
            $assembly.Write((ConvertTo-FullPath $tempPath))
        }
    }
    finally {
        $assembly.Dispose()
    }

    if ($totalExpanded -gt 0) {
        Move-Item -LiteralPath $tempPath -Destination $Path -Force
    }

    return [PSCustomObject]@{
        ExpandedShortBranchCount = $totalExpanded
        SanitizedMethodCount = $sanitizedMethodCount
        InvalidTargetCount = $invalidTargets.Count
    }
}

function New-ObfuscarConfig {
    param(
        [Parameter(Mandatory = $true)][string]$InputDll,
        [Parameter(Mandatory = $true)][string]$OutputDir,
        [Parameter(Mandatory = $true)][object]$Scan,
        [Parameter(Mandatory = $true)][string[]]$AssemblySearchPaths,
        [Parameter(Mandatory = $true)][string]$ConfigPath
    )

    $lines = New-Object System.Collections.Generic.List[string]
    [void]$lines.Add('<?xml version="1.0" encoding="utf-8" ?>')
    [void]$lines.Add('<Obfuscator>')
    [void]$lines.Add("  <Var name=""InPath"" value=""$(Get-XmlEscaped (Split-Path -Parent $InputDll))"" />")
    [void]$lines.Add("  <Var name=""OutPath"" value=""$(Get-XmlEscaped $OutputDir)"" />")
    [void]$lines.Add('  <Var name="KeepPublicApi" value="true" />')
    [void]$lines.Add('  <Var name="HidePrivateApi" value="true" />')
    # ローカル DLL の文字列変換は秘密を守れないため、Obfuscar/Cecil とも無効化する。
    $hideStrings = "false"
    [void]$lines.Add("  <Var name=""HideStrings"" value=""$hideStrings"" />")
    [void]$lines.Add('  <Var name="RenameProperties" value="false" />')
    [void]$lines.Add('  <Var name="RenameEvents" value="false" />')
    [void]$lines.Add('  <Var name="ReuseNames" value="true" />')
    [void]$lines.Add('  <Var name="UseUnicodeNames" value="false" />')
    [void]$lines.Add('  <Var name="SuppressIldasm" value="true" />')

    foreach ($path in $AssemblySearchPaths) {
        [void]$lines.Add("  <AssemblySearchPath path=""$(Get-XmlEscaped $path)"" />")
    }

    [void]$lines.Add("  <Module file=""$(Get-XmlEscaped $InputDll)"">")

    foreach ($method in $UnityMagicMethods) {
        [void]$lines.Add("    <SkipMethod type=""*"" name=""$(Get-XmlEscaped $method)"" />")
    }

    foreach ($method in $Scan.AttributeMethods) {
        $typeName = if ([string]::IsNullOrWhiteSpace($method.Type)) { "*" } else { $method.Type }
        [void]$lines.Add("    <SkipMethod type=""$(Get-XmlEscaped $typeName)"" name=""$(Get-XmlEscaped $method.Method)"" />")
    }

    foreach ($typeName in $Scan.EditorWindowTypes) {
        [void]$lines.Add("    <SkipType name=""$(Get-XmlEscaped $typeName)"" skipMethods=""true"" skipProperties=""true"" skipFields=""true"" skipEvents=""true"" />")
    }

    foreach ($typeName in $Scan.VrcSdkCallbackTypes) {
        [void]$lines.Add("    <SkipType name=""$(Get-XmlEscaped $typeName)"" skipMethods=""true"" skipProperties=""true"" skipFields=""true"" skipEvents=""true"" />")
    }

    foreach ($typeName in $Scan.EnumTypes) {
        [void]$lines.Add("    <SkipType name=""$(Get-XmlEscaped $typeName)"" skipFields=""true"" />")
    }

    foreach ($typeName in Get-UnitySerializedFieldContractTypes -Path $InputDll) {
        [void]$lines.Add("    <SkipType name=""$(Get-XmlEscaped $typeName)"" skipFields=""true"" />")
    }

    if ($EnableCecilStringEncryption -and -not $DisableCecilStringEncryption) {
        [void]$lines.Add("    <SkipType name=""$(Get-XmlEscaped $StringDecryptorTypeName)"" skipMethods=""true"" skipProperties=""true"" skipFields=""true"" skipEvents=""true"" />")
    }

    [void]$lines.Add('  </Module>')
    [void]$lines.Add('</Obfuscator>')

    Set-Content -LiteralPath $ConfigPath -Value $lines -Encoding UTF8
}

function Test-BinaryLeak {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [switch]$AllowDocumentNames
    )

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
    $unicodeEven = [System.Text.Encoding]::Unicode.GetString($bytes)
    $unicodeOdd = if ($bytes.Length -gt 1) {
        [System.Text.Encoding]::Unicode.GetString($bytes, 1, $bytes.Length - 1)
    } else {
        ""
    }
    $unicode = "$unicodeEven`n$unicodeOdd"

    $problems = New-Object System.Collections.Generic.List[string]
    $userName = [Environment]::UserName
    $tempPath = [System.IO.Path]::GetTempPath()
    $configuredCertificatePath = if ([string]::IsNullOrWhiteSpace($CodeSigningCertificatePath)) { "" } else { ConvertTo-FullPath $CodeSigningCertificatePath }
    $allowlist = Get-AllowlistSet -Path $BinaryLeakAllowlistPath
    $denyLiterals = @($allowlist |
        Where-Object { $_.StartsWith("DenyLiteral:", [StringComparison]::Ordinal) } |
        ForEach-Object { $_.Substring("DenyLiteral:".Length) })
    $literalChecks = @(
        @{ Name = "current user name"; Pattern = $userName; AllowKey = "" },
        @{ Name = "repo absolute path"; Pattern = (ConvertTo-FullPath $RepoRoot); AllowKey = "" },
        @{ Name = "CI workspace path"; Pattern = $env:GITHUB_WORKSPACE; AllowKey = "" },
        @{ Name = "PFX/certificate private path"; Pattern = $configuredCertificatePath; AllowKey = "" },
        @{ Name = "temporary directory path"; Pattern = $tempPath; AllowKey = "" },
        @{ Name = "repo source path"; Pattern = "\Packages\com.nickel-jp.avatar-recovery\Editor\"; AllowKey = "" },
        @{ Name = "C drive user path"; Pattern = "C:\Users\"; AllowKey = "" },
        @{ Name = "macOS user path"; Pattern = "/Users/"; AllowKey = "" },
        @{ Name = "VS Code workspace marker"; Pattern = ".vscode"; AllowKey = "" },
        @{ Name = "IDEA workspace marker"; Pattern = ".idea"; AllowKey = "" },
        @{ Name = "object build folder"; Pattern = "obj\"; AllowKey = "" },
        @{ Name = "binary build folder"; Pattern = "bin\"; AllowKey = "" },
        @{ Name = "PDB extension"; Pattern = ".pdb"; AllowKey = "" },
        @{ Name = "MDB extension"; Pattern = ".mdb"; AllowKey = "" },
        @{ Name = "PFX extension"; Pattern = ".pfx"; AllowKey = "" },
        @{ Name = "P12 extension"; Pattern = ".p12"; AllowKey = "" },
        @{ Name = "private key marker"; Pattern = "PRIVATE KEY"; AllowKey = "" },
        @{ Name = "RSA private key marker"; Pattern = "BEGIN RSA PRIVATE KEY"; AllowKey = "" },
        @{ Name = "generic private key marker"; Pattern = "BEGIN PRIVATE KEY"; AllowKey = "" },
        @{ Name = "password marker"; Pattern = "Password="; AllowKey = "" },
        @{ Name = "token marker"; Pattern = "Token="; AllowKey = "" },
        @{ Name = "api key marker"; Pattern = "ApiKey="; AllowKey = "" },
        @{ Name = "secret marker"; Pattern = "Secret="; AllowKey = "" },
        @{ Name = "Unity-incompatible core library reference"; Pattern = "System.Private.CoreLib"; AllowKey = "" },
        @{ Name = "local HTTP URL"; Pattern = "http://localhost"; AllowKey = "" },
        @{ Name = "local HTTPS URL"; Pattern = "https://localhost"; AllowKey = "" },
        @{ Name = "loopback URL"; Pattern = "127.0.0.1"; AllowKey = "" },
        @{ Name = "Unity Assets path"; Pattern = "Assets/"; AllowKey = "Literal:Assets/" },
        @{ Name = "Unity Assets path"; Pattern = "Assets\"; AllowKey = "Literal:Assets\" },
        @{ Name = "Unity Packages path"; Pattern = "Packages/"; AllowKey = "Literal:Packages/" },
        @{ Name = "Unity Packages path"; Pattern = "Packages\"; AllowKey = "Literal:Packages\" },
        @{ Name = "VRCA extension"; Pattern = ".vrca"; AllowKey = "Literal:.vrca" },
        @{ Name = "VRCW extension"; Pattern = ".vrcw"; AllowKey = "Literal:.vrcw" },
        @{ Name = "VRCP extension"; Pattern = ".vrcp"; AllowKey = "Literal:.vrcp" }
    )

    foreach ($check in $literalChecks) {
        if ([string]::IsNullOrWhiteSpace($check.Pattern)) {
            continue
        }

        if (-not [string]::IsNullOrWhiteSpace($check.AllowKey) -and $allowlist.Contains($check.AllowKey)) {
            continue
        }

        if ($ascii.Contains($check.Pattern) -or $unicode.Contains($check.Pattern)) {
            [void]$problems.Add($check.Name)
        }
    }

    foreach ($denyLiteral in $denyLiterals) {
        if ([string]::IsNullOrWhiteSpace($denyLiteral)) {
            throw "Binary leak deny rule must not be empty: $BinaryLeakAllowlistPath"
        }
        if ($ascii.Contains($denyLiteral) -or $unicode.Contains($denyLiteral)) {
            [void]$problems.Add("forbidden literal '$denyLiteral'")
        }
    }

    if (-not $AllowDocumentNames) {
        if ($ascii -match '\\Packages\\com\.nickel-jp\.avatar-recovery\\Editor\\[^\x00-\x1F]+?\.cs' -or
            $unicode -match '\\Packages\\com\.nickel-jp\.avatar-recovery\\Editor\\[^\x00-\x1F]+?\.cs') {
            [void]$problems.Add("source document path")
        }
    }

    if ($ascii -match '[A-Za-z0-9_./\\-]+\.cs(\x00|\s|$)' -or
        $unicode -match '[A-Za-z0-9_./\\-]+\.cs(\x00|\s|$)') {
        [void]$problems.Add("source file name")
    }

    $codeSigningPassword = Get-CodeSigningPassword
    if (-not [string]::IsNullOrEmpty($codeSigningPassword)) {
        if ($ascii.Contains($codeSigningPassword) -or $unicode.Contains($codeSigningPassword)) {
            [void]$problems.Add("code signing password value")
        }
    }

    if ($problems.Count -gt 0) {
        throw "DLL leak check failed for ${Path}: $($problems -join ', ')"
    }
}

function Test-StringHidingProbeAbsent {
    param([Parameter(Mandatory = $true)][string]$Path)

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
    $unicodeEven = [System.Text.Encoding]::Unicode.GetString($bytes)
    $unicodeOdd = if ($bytes.Length -gt 1) {
        [System.Text.Encoding]::Unicode.GetString($bytes, 1, $bytes.Length - 1)
    } else {
        ""
    }
    $unicode = "$unicodeEven`n$unicodeOdd"
    if ($ascii.Contains($StringHidingProbe) -or $unicode.Contains($StringHidingProbe)) {
        throw "String hiding protection did not remove the plaintext marker: $StringHidingProbe"
    }
}

function ConvertTo-LiteralPreview {
    param([Parameter(Mandatory = $true)][string]$Value)

    $normalized = $Value.Replace("`r", "\r").Replace("`n", "\n").Replace("`t", "\t")
    if ($normalized.Length -le 120) {
        return $normalized
    }

    return $normalized.Substring(0, 120) + "..."
}

function Get-HideStringsImpactReport {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][object]$StringEncryptionReport
    )

    Ensure-MonoCecilLoaded

    $sensitivePlaintexts = @(
        $StringHidingProbe,
        "runtime integrity sidecar was not found",
        "runtime integrity signature verification failed",
        "AVATAR_RECOVERY_CODE_SIGNING_PASSWORD",
        "SIGNPATH_API_TOKEN",
        "System.Private.CoreLib"
    )
    $sensitiveRegexRules = @(
        [PSCustomObject]@{ Name = "PrivateKey"; Pattern = '-----BEGIN [A-Z ]*PRIVATE KEY-----' },
        [PSCustomObject]@{ Name = "WindowsRepoPath"; Pattern = '(?i)[A-Z]:\\Users\\[^\\]+\\avatar-recovery-unity' },
        [PSCustomObject]@{ Name = "PackageSourcePath"; Pattern = '\\Packages\\com\.nickel-jp\.avatar-recovery\\Editor\\' },
        [PSCustomObject]@{ Name = "CredentialMarker"; Pattern = '(?i)(Password=|ApiKey=|Secret=|Token=)' }
    )

    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly((ConvertTo-FullPath $Path))
    $uniqueLiterals = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $samples = New-Object System.Collections.Generic.List[object]
    $sensitiveHits = New-Object System.Collections.Generic.List[object]
    $literalCount = 0
    $encryptedBlobLiteralCount = 0
    $longPlaintextLiteralCount = 0

    try {
        foreach ($type in Get-CecilTypeDefinitions -Assembly $assembly) {
            $typeName = $type.FullName -replace '/', '+'
            foreach ($method in $type.Methods) {
                if (-not $method.HasBody) {
                    continue
                }

                $methodKey = "$typeName|$($method.Name)"
                foreach ($instruction in $method.Body.Instructions) {
                    if ($instruction.OpCode.Code -ne [Mono.Cecil.Cil.Code]::Ldstr -or $null -eq $instruction.Operand) {
                        continue
                    }

                    $literal = [string]$instruction.Operand
                    if ([string]::IsNullOrEmpty($literal)) {
                        continue
                    }

                    $literalCount++
                    [void]$uniqueLiterals.Add($literal)
                    $isEncryptedBlob = $literal.StartsWith($StringEncryptionBlobPrefix, [StringComparison]::Ordinal)
                    if ($isEncryptedBlob) {
                        $encryptedBlobLiteralCount++
                        continue
                    }

                    if ($literal.Length -ge 80) {
                        $longPlaintextLiteralCount++
                    }
                    if ($samples.Count -lt 25) {
                        [void]$samples.Add([PSCustomObject]@{
                            Method = $methodKey
                            Length = $literal.Length
                            Preview = ConvertTo-LiteralPreview -Value $literal
                        })
                    }

                    foreach ($sensitivePlaintext in $sensitivePlaintexts) {
                        if ($literal.Contains($sensitivePlaintext)) {
                            [void]$sensitiveHits.Add([PSCustomObject]@{
                                Rule = "Literal:$sensitivePlaintext"
                                Method = $methodKey
                                Length = $literal.Length
                                Preview = ConvertTo-LiteralPreview -Value $literal
                            })
                        }
                    }

                    foreach ($rule in $sensitiveRegexRules) {
                        if ([regex]::IsMatch($literal, $rule.Pattern)) {
                            [void]$sensitiveHits.Add([PSCustomObject]@{
                                Rule = $rule.Name
                                Method = $methodKey
                                Length = $literal.Length
                                Preview = ConvertTo-LiteralPreview -Value $literal
                            })
                        }
                    }
                }
            }
        }
    }
    finally {
        $assembly.Dispose()
    }

    if ($sensitiveHits.Count -gt 0) {
        throw "HideStrings disabled impact scan found sensitive plaintext: $($sensitiveHits[0].Rule) in $($sensitiveHits[0].Method)"
    }

    return [PSCustomObject]@{
        Enabled = $true
        HideStringsDisabled = $true
        ManagedBy = if ($EnableCecilStringEncryption -and -not $DisableCecilStringEncryption) { "CecilStringEncryptionAllowlistAndRiskScan" } else { "PlaintextRiskScanNoEncryption" }
        StringProtectionProvider = if ($EnableCecilStringEncryption -and -not $DisableCecilStringEncryption) { "CecilStringEncryption" } else { "None" }
        LdstrLiteralCount = $literalCount
        UniqueLdstrLiteralCount = $uniqueLiterals.Count
        EncryptedBlobLiteralCount = $encryptedBlobLiteralCount
        PlaintextLiteralCount = ($literalCount - $encryptedBlobLiteralCount)
        LongPlaintextLiteralCount = $longPlaintextLiteralCount
        SensitivePlaintextHitCount = $sensitiveHits.Count
        InlineByteArrayStringCount = if ($StringEncryptionReport.PSObject.Properties["InlineByteArrayStringCount"]) { [int]$StringEncryptionReport.InlineByteArrayStringCount } else { 0 }
        EncodedBlobStringCount = if ($StringEncryptionReport.PSObject.Properties["EncodedBlobStringCount"]) { [int]$StringEncryptionReport.EncodedBlobStringCount } else { 0 }
        Samples = @($samples.ToArray())
    }
}

function ConvertTo-OpaqueDocumentName {
    param(
        [Parameter(Mandatory = $true)][string]$Original,
        [Parameter(Mandatory = $true)][int]$Length
    )

    # PE 内の長さを変えず、元フォルダー名・型名・ファイル名を一切引き継がない。
    $name = "AvatarRecoveryBuild/document.bin"
    if ($name.Length -gt $Length) {
        $name = "source.bin"
    }
    while ($name.Length -lt $Length) {
        $name += "_"
    }
    return $name.Substring(0, $Length)
}

function ConvertTo-SafeDebugSymbolName {
    param(
        [Parameter(Mandatory = $true)][int]$Length
    )

    $name = "AvatarRecoveryBuild/symbols.bin"
    while ($name.Length -lt $Length) {
        $name += "_"
    }
    return $name.Substring(0, $Length)
}

function Clear-SourceDocumentPaths {
    param([Parameter(Mandatory = $true)][string]$Path)

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
    $matches = [regex]::Matches(
        $ascii,
        '\\Packages\\com\.nickel-jp\.avatar-recovery\\Editor\\[^\x00-\x1F]+?\.cs')

    foreach ($match in $matches) {
        $replacement = ConvertTo-OpaqueDocumentName -Original $match.Value -Length $match.Value.Length
        $replacementBytes = [System.Text.Encoding]::ASCII.GetBytes($replacement)
        [Array]::Copy($replacementBytes, 0, $bytes, $match.Index, $replacementBytes.Length)
    }

    if ($matches.Count -gt 0) {
        [System.IO.File]::WriteAllBytes($Path, $bytes)
    }

    return $matches.Count
}

function Clear-DebugSymbolPaths {
    param([Parameter(Mandatory = $true)][string]$Path)

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
    $matches = [regex]::Matches(
        $ascii,
        '[A-Za-z0-9_.:\\/\-]+\.pdb')

    foreach ($match in $matches) {
        $replacement = ConvertTo-SafeDebugSymbolName -Length $match.Value.Length
        $replacementBytes = [System.Text.Encoding]::ASCII.GetBytes($replacement)
        [Array]::Copy($replacementBytes, 0, $bytes, $match.Index, $replacementBytes.Length)
    }

    if ($matches.Count -gt 0) {
        [System.IO.File]::WriteAllBytes($Path, $bytes)
    }

    return $matches.Count
}

function Get-Sha256HexLower {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "SHA-256 target file was not found: $Path"
    }

    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-StreamSha256HexLower {
    param([Parameter(Mandatory = $true)][System.IO.Stream]$Stream)

    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hash = $sha256.ComputeHash($Stream)
        return (($hash | ForEach-Object { $_.ToString("x2") }) -join "")
    }
    finally {
        $sha256.Dispose()
    }
}

function Get-ExpressionMenuNormalizerFileReport {
    param(
        [Parameter(Mandatory = $true)][string]$RootPath,
        [Parameter(Mandatory = $true)][string]$FileName
    )

    $path = Join-Path $RootPath $FileName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "ExpressionMenuNormalizer の必須ファイルが見つかりません: $path"
    }

    $item = Get-Item -LiteralPath $path
    $signature = if ($ExpressionMenuNormalizerSignedFileNames -contains $FileName) {
        Get-AuthenticodeSignature -LiteralPath $path
    } else {
        $null
    }

    return [PSCustomObject]@{
        Name = $FileName
        Length = [long]$item.Length
        SHA256 = Get-Sha256HexLower -Path $path
        AuthenticodeStatus = if ($null -ne $signature) { [string]$signature.Status } else { "NotApplicable" }
        SignerThumbprint = if ($null -ne $signature -and $null -ne $signature.SignerCertificate) {
            ($signature.SignerCertificate.Thumbprint -replace '\s', '').ToUpperInvariant()
        } else {
            ""
        }
    }
}

function Test-ExpressionMenuNormalizerManifest {
    param(
        [Parameter(Mandatory = $true)][string]$RootPath,
        [Parameter(Mandatory = $true)][object[]]$ExpectedFiles
    )

    $manifestPath = Join-Path $RootPath $ExpressionMenuNormalizerManifestFileName
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "ExpressionMenuNormalizer SHA-256 manifest was not found: $manifestPath"
    }

    $manifestEntries = @{}
    foreach ($line in Get-Content -LiteralPath $manifestPath -Encoding UTF8) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith("#")) {
            continue
        }

        $match = [regex]::Match($trimmed, '^(?<Hash>[0-9A-Fa-f]{64})  (?<Name>[^\\/]+)$')
        if (-not $match.Success) {
            throw "ExpressionMenuNormalizer SHA-256 manifest has an invalid line: $line"
        }

        $name = $match.Groups["Name"].Value
        if ($manifestEntries.ContainsKey($name)) {
            throw "ExpressionMenuNormalizer SHA-256 manifest contains a duplicate file: $name"
        }
        $manifestEntries[$name] = $match.Groups["Hash"].Value.ToLowerInvariant()
    }

    $expectedPayloadFiles = @(
        $ExpectedFiles |
            Where-Object { $_.Name -ne $ExpressionMenuNormalizerManifestFileName }
    )
    if ($manifestEntries.Count -ne $expectedPayloadFiles.Count) {
        throw (
            "ExpressionMenuNormalizer SHA-256 manifest file count mismatch. " +
            "Expected $($expectedPayloadFiles.Count), found $($manifestEntries.Count).")
    }

    foreach ($expectedFile in $expectedPayloadFiles) {
        if (-not $manifestEntries.ContainsKey($expectedFile.Name)) {
            throw "ExpressionMenuNormalizer SHA-256 manifest is missing: $($expectedFile.Name)"
        }
        if ($manifestEntries[$expectedFile.Name] -ne $expectedFile.SHA256) {
            throw "ExpressionMenuNormalizer SHA-256 manifest mismatch: $($expectedFile.Name)"
        }
    }
}

function Test-ExpressionMenuNormalizerPackageDirectory {
    param(
        [Parameter(Mandatory = $true)][string]$RootPath,
        [Parameter(Mandatory = $true)]$ExpectedReport,
        [Parameter(Mandatory = $true)]$Context
    )

    if (-not (Test-Path -LiteralPath $RootPath -PathType Container)) {
        throw "ExpressionMenuNormalizer package directory was not found: $RootPath"
    }

    $nestedDirectories = @(Get-ChildItem -LiteralPath $RootPath -Directory -Force)
    if ($nestedDirectories.Count -ne 0) {
        throw (
            "ExpressionMenuNormalizer package must contain files only at its root: " +
            ($nestedDirectories.Name -join ", "))
    }

    $actualFiles = @(Get-ChildItem -LiteralPath $RootPath -File -Force)
    $expectedFiles = @($ExpectedReport.Files)
    if ($actualFiles.Count -ne $expectedFiles.Count) {
        throw (
            "ExpressionMenuNormalizer package file count mismatch. " +
            "Expected $($expectedFiles.Count), found $($actualFiles.Count): " +
            ($actualFiles.Name -join ", "))
    }

    $actualNameSet = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($actualFile in $actualFiles) {
        [void]$actualNameSet.Add($actualFile.Name)
    }

    foreach ($expectedFile in $expectedFiles) {
        if (-not $actualNameSet.Contains([string]$expectedFile.Name)) {
            throw "ExpressionMenuNormalizer package is missing: $($expectedFile.Name)"
        }

        $path = Join-Path $RootPath $expectedFile.Name
        $actualLength = (Get-Item -LiteralPath $path).Length
        if ([long]$actualLength -ne [long]$expectedFile.Length) {
            throw "ExpressionMenuNormalizer package length mismatch: $($expectedFile.Name)"
        }

        $actualHash = Get-Sha256HexLower -Path $path
        if ($actualHash -ne $expectedFile.SHA256) {
            throw "ExpressionMenuNormalizer package SHA-256 mismatch: $($expectedFile.Name)"
        }

        if ($ExpressionMenuNormalizerSignedFileNames -contains $expectedFile.Name) {
            Test-CodeSignature -Path $path -Context $Context
        }
    }

    Test-ExpressionMenuNormalizerManifest -RootPath $RootPath -ExpectedFiles $expectedFiles
}

function Write-ExpressionMenuNormalizerIntegritySource {
    param(
        [Parameter(Mandatory = $true)]$ExpectedReport,
        [string]$TargetPath = ""
    )

    if ([string]::IsNullOrWhiteSpace($TargetPath)) {
        $TargetPath = $ExpressionMenuNormalizerIntegritySourcePath
    }

    if (-not (Test-Path -LiteralPath $TargetPath -PathType Leaf)) {
        throw (
            "ExpressionMenuNormalizer integrity source was not found: " +
            $TargetPath)
    }

    $hashes = @{}
    foreach ($fileName in $ExpressionMenuNormalizerRequiredFileNames) {
        $fileReports = @(
            $ExpectedReport.Files |
                Where-Object {
                    [string]::Equals(
                        [string]$_.Name,
                        $fileName,
                        [StringComparison]::Ordinal)
                }
        )
        if ($fileReports.Count -ne 1) {
            throw (
                "Expected exactly one verified SHA-256 for " +
                "ExpressionMenuNormalizer payload file: $fileName")
        }

        $expectedHash = [string]$fileReports[0].SHA256
        if ([string]::IsNullOrWhiteSpace($expectedHash) -or
            -not [regex]::IsMatch($expectedHash, '^[0-9a-f]{64}$')) {
            throw (
                "Expected exactly one verified SHA-256 for " +
                "ExpressionMenuNormalizer payload file: $fileName")
        }
        $hashes[$fileName] = $expectedHash
    }

    $source = @"
namespace EditorTools.AvatarRecovery
{
    /// <summary>
    /// 配布ビルド時に、検証済みExpressionMenuNormalizer成果物の
    /// 署名後SHA-256へ置換される。
    /// </summary>
    internal static class ExpressionMenuNormalizerPayloadIntegrity
    {
        internal const string ToolSha256 = "$($hashes['ExpressionMenuNormalizer.exe'])";

        internal const string ConfigSha256 = "$($hashes['ExpressionMenuNormalizer.exe.config'])";

        internal const string DependencySha256 = "$($hashes['AssetsTools.NET.dll'])";

        internal const string TextureDependencySha256 = "$($hashes['AssetsTools.NET.Texture.dll'])";

        internal const string TextureDecoderDependencySha256 = "$($hashes['AssetRipper.TextureDecoder.dll'])";

        internal const string BuffersDependencySha256 = "$($hashes['System.Buffers.dll'])";

        internal const string HalfDependencySha256 = "$($hashes['System.Half.dll'])";

        internal const string MemoryDependencySha256 = "$($hashes['System.Memory.dll'])";

        internal const string NumericsDependencySha256 = "$($hashes['System.Numerics.Vectors.dll'])";

        internal const string UnsafeDependencySha256 = "$($hashes['System.Runtime.CompilerServices.Unsafe.dll'])";

        internal const string UnityCrunchDependencySha256 = "$($hashes['crunchunity.dll'])";

        internal const string ClassPackageSha256 = "$($hashes['class.tpk'])";

        internal const string LicenseSha256 = "$($hashes['AssetsTools.NET.LICENSE.txt'])";

        internal const string TextureDecoderLicenseSha256 = "$($hashes['AssetRipper.TextureDecoder.LICENSE.txt'])";

        internal const string UnityCrunchLicenseSha256 = "$($hashes['Crunch.LICENSE.txt'])";

        internal const string RuntimeDependenciesLicenseSha256 = "$($hashes['RuntimeDependencies.LICENSE.txt'])";

        internal const string NoticesSha256 = "$($hashes['THIRD_PARTY_NOTICES.md'])";
    }
}
"@

    Write-TextUtf8NoBom `
        -Path $TargetPath `
        -Value ($source + "`n")

    $verifiedSource = Get-Content `
        -LiteralPath $TargetPath `
        -Raw `
        -Encoding UTF8
    foreach ($hash in $hashes.Values) {
        if (-not $verifiedSource.Contains('"' + $hash + '"')) {
            throw (
                "ExpressionMenuNormalizer integrity source verification " +
                "failed for SHA-256: $hash")
        }
    }

    Write-Host (
        "Embedded verified ExpressionMenuNormalizer payload hashes: " +
        $TargetPath)
}

function Test-CompiledExpressionMenuNormalizerIntegrity {
    param(
        [Parameter(Mandatory = $true)][string]$DllPath,
        [Parameter(Mandatory = $true)]$ExpectedReport
    )

    Ensure-MonoCecilLoaded

    $fieldToFileName = [ordered]@{
        ToolSha256 = "ExpressionMenuNormalizer.exe"
        ConfigSha256 = "ExpressionMenuNormalizer.exe.config"
        DependencySha256 = "AssetsTools.NET.dll"
        TextureDependencySha256 = "AssetsTools.NET.Texture.dll"
        TextureDecoderDependencySha256 = "AssetRipper.TextureDecoder.dll"
        BuffersDependencySha256 = "System.Buffers.dll"
        HalfDependencySha256 = "System.Half.dll"
        MemoryDependencySha256 = "System.Memory.dll"
        NumericsDependencySha256 = "System.Numerics.Vectors.dll"
        UnsafeDependencySha256 = "System.Runtime.CompilerServices.Unsafe.dll"
        UnityCrunchDependencySha256 = "crunchunity.dll"
        ClassPackageSha256 = "class.tpk"
        LicenseSha256 = "AssetsTools.NET.LICENSE.txt"
        TextureDecoderLicenseSha256 = "AssetRipper.TextureDecoder.LICENSE.txt"
        UnityCrunchLicenseSha256 = "Crunch.LICENSE.txt"
        RuntimeDependenciesLicenseSha256 = "RuntimeDependencies.LICENSE.txt"
        NoticesSha256 = "THIRD_PARTY_NOTICES.md"
    }

    $assembly = [Mono.Cecil.AssemblyDefinition]::ReadAssembly(
        (ConvertTo-FullPath $DllPath))
    try {
        $types = @(Get-CecilTypeDefinitions -Assembly $assembly)
        $integrityType = $types |
            Where-Object {
                $_.FullName -eq (
                    "EditorTools.AvatarRecovery." +
                    "ExpressionMenuNormalizerPayloadIntegrity")
            } |
            Select-Object -First 1
        if ($null -eq $integrityType) {
            throw (
                "Compiled ExpressionMenuNormalizer integrity type was not found: " +
                $DllPath)
        }

        $runnerType = $types |
            Where-Object {
                $_.FullName -eq (
                    "EditorTools.AvatarRecovery." +
                    "ExpressionMenuNormalizerRunner")
            } |
            Select-Object -First 1
        if ($null -eq $runnerType) {
            throw (
                "Compiled ExpressionMenuNormalizer runner type was not found: " +
                $DllPath)
        }

        $runnerStringLiterals =
            [System.Collections.Generic.HashSet[string]]::new(
                [StringComparer]::Ordinal)
        foreach ($method in $runnerType.Methods) {
            if (-not $method.HasBody) {
                continue
            }

            foreach ($instruction in $method.Body.Instructions) {
                if ($instruction.OpCode.Code -eq [Mono.Cecil.Cil.Code]::Ldstr -and
                    $instruction.Operand -is [string]) {
                    [void]$runnerStringLiterals.Add(
                        [string]$instruction.Operand)
                }
            }
        }

        foreach ($entry in $fieldToFileName.GetEnumerator()) {
            $fileReports = @(
                $ExpectedReport.Files |
                    Where-Object {
                        [string]::Equals(
                            [string]$_.Name,
                            [string]$entry.Value,
                            [StringComparison]::Ordinal)
                    }
            )
            if ($fileReports.Count -ne 1) {
                throw (
                    "Compiled integrity verification requires exactly one " +
                    "SHA-256 for $($entry.Value).")
            }

            $expectedHash = [string]$fileReports[0].SHA256
            if (-not [regex]::IsMatch(
                    $expectedHash,
                    '^[0-9a-f]{64}$')) {
                throw (
                    "Compiled integrity verification requires exactly one " +
                    "SHA-256 for $($entry.Value).")
            }
            $field = @(
                $integrityType.Fields |
                    Where-Object {
                        [string]::Equals(
                            $_.Name,
                            [string]$entry.Key,
                            [StringComparison]::Ordinal)
                    }
            )
            if ($field.Count -ne 1 -or
                -not $field[0].HasConstant -or
                -not [string]::Equals(
                    [string]$field[0].Constant,
                    $expectedHash,
                    [StringComparison]::Ordinal)) {
                throw (
                    "Compiled ExpressionMenuNormalizer integrity constant " +
                    "mismatch: $($entry.Key) / $($entry.Value)")
            }

            if (-not $runnerStringLiterals.Contains($expectedHash)) {
                throw (
                    "Compiled ExpressionMenuNormalizer runner does not contain " +
                    "the pinned SHA-256 for $($entry.Value).")
            }
        }
    }
    finally {
        $assembly.Dispose()
    }

    Write-Host (
        "Verified compiled ExpressionMenuNormalizer payload hashes: " +
        "$($fieldToFileName.Count)")
}

function Invoke-ExpressionMenuNormalizerBuildAndStage {
    param([Parameter(Mandatory = $true)]$Context)

    # 旧版の残骸を誤って再配布しないよう、Helper 検証前に専用ステージだけを消去する。
    if (Test-Path -LiteralPath $ExpressionMenuNormalizerStageRoot) {
        Remove-SafeDirectory $ExpressionMenuNormalizerStageRoot
    }

    if (-not (Test-Path -LiteralPath $ExpressionMenuNormalizerProjectPath -PathType Leaf)) {
        throw (
            "ExpressionMenuNormalizer helper project was not found at the required path: " +
            "$ExpressionMenuNormalizerProjectPath. " +
            "Expected contract: Build\ExpressionMenuNormalizer\ExpressionMenuNormalizer.csproj " +
            "targeting $ExpressionMenuNormalizerTargetFramework.")
    }

    [xml]$projectXml = Get-Content -LiteralPath $ExpressionMenuNormalizerProjectPath -Raw
    $targetFrameworks = New-Object System.Collections.Generic.List[string]
    foreach ($node in $projectXml.SelectNodes(
            "//*[local-name()='TargetFramework' or local-name()='TargetFrameworks']")) {
        foreach ($framework in ([string]$node.InnerText).Split(";")) {
            if (-not [string]::IsNullOrWhiteSpace($framework)) {
                [void]$targetFrameworks.Add($framework.Trim())
            }
        }
    }
    if (-not $targetFrameworks.Contains($ExpressionMenuNormalizerTargetFramework)) {
        throw (
            "ExpressionMenuNormalizer helper must target " +
            "$ExpressionMenuNormalizerTargetFramework. Found: " +
            ($targetFrameworks -join ", "))
    }

    $platformTargetNode = $projectXml.SelectSingleNode(
        "//*[local-name()='PlatformTarget']")
    $platformTarget = if ($null -eq $platformTargetNode) {
        ""
    } else {
        ([string]$platformTargetNode.InnerText).Trim()
    }
    if (-not [string]::Equals(
            $platformTarget,
            "x64",
            [StringComparison]::OrdinalIgnoreCase)) {
        throw (
            "ExpressionMenuNormalizer helper must target Windows x64. " +
            "Found PlatformTarget: $platformTarget")
    }

    $assetsToolsPackageReferences = @(
        $projectXml.SelectNodes(
            "//*[local-name()='PackageReference' and @Include='AssetsTools.NET']")
    )
    $assetsToolsDirectReferences = @(
        $projectXml.SelectNodes(
            "//*[local-name()='Reference' and @Include='AssetsTools.NET']")
    )
    if ($assetsToolsPackageReferences.Count -ne 1 -or
        $assetsToolsDirectReferences.Count -ne 0) {
        throw (
            "ExpressionMenuNormalizer must use exactly one official AssetsTools.NET " +
            "PackageReference and no direct DLL reference.")
    }

    $assetsToolsPackageReference = $assetsToolsPackageReferences[0]
    $assetsToolsPackageVersion = [string]$assetsToolsPackageReference.GetAttribute("Version")
    if ([string]::IsNullOrWhiteSpace($assetsToolsPackageVersion)) {
        $versionNode = $assetsToolsPackageReference.SelectSingleNode("*[local-name()='Version']")
        if ($null -ne $versionNode) {
            $assetsToolsPackageVersion = [string]$versionNode.InnerText
        }
    }
    if (-not [string]::Equals(
            $assetsToolsPackageVersion,
            $ExpressionMenuNormalizerAssetsToolsVersion,
            [StringComparison]::Ordinal)) {
        throw (
            "ExpressionMenuNormalizer AssetsTools.NET PackageReference must be exactly " +
            "$ExpressionMenuNormalizerAssetsToolsVersion. Found: $assetsToolsPackageVersion")
    }

    $texturePackageReferences = @(
        $projectXml.SelectNodes(
            "//*[local-name()='PackageReference' and @Include='AssetsTools.NET.Texture']")
    )
    $textureDirectReferences = @(
        $projectXml.SelectNodes(
            "//*[local-name()='Reference' and @Include='AssetsTools.NET.Texture']")
    )
    if ($texturePackageReferences.Count -ne 1 -or
        $textureDirectReferences.Count -ne 0) {
        throw (
            "ExpressionMenuNormalizer must use exactly one official " +
            "AssetsTools.NET.Texture PackageReference and no direct DLL reference.")
    }

    $texturePackageReference = $texturePackageReferences[0]
    $texturePackageVersion = [string]$texturePackageReference.GetAttribute("Version")
    if ([string]::IsNullOrWhiteSpace($texturePackageVersion)) {
        $versionNode = $texturePackageReference.SelectSingleNode("*[local-name()='Version']")
        if ($null -ne $versionNode) {
            $texturePackageVersion = [string]$versionNode.InnerText
        }
    }
    if (-not [string]::Equals(
            $texturePackageVersion,
            $ExpressionMenuNormalizerTextureVersion,
            [StringComparison]::Ordinal)) {
        throw (
            "ExpressionMenuNormalizer AssetsTools.NET.Texture PackageReference " +
            "must be exactly $ExpressionMenuNormalizerTextureVersion. " +
            "Found: $texturePackageVersion")
    }

    $buildOutputRoot = Join-Path $ProtectionRoot "expression-menu-normalizer-build"
    Remove-SafeDirectory $buildOutputRoot
    Ensure-Directory $buildOutputRoot

    $buildOutput = & dotnet build $ExpressionMenuNormalizerProjectPath `
        --configuration $ExpressionMenuNormalizerConfiguration `
        --framework $ExpressionMenuNormalizerTargetFramework `
        --output $buildOutputRoot `
        --nologo 2>&1
    $buildExitCode = $LASTEXITCODE
    $buildOutputText = ($buildOutput | Out-String).Trim()
    if ($buildExitCode -ne 0) {
        throw (
            "ExpressionMenuNormalizer $ExpressionMenuNormalizerTargetFramework build failed " +
            "(exit code $buildExitCode).$([Environment]::NewLine)$buildOutputText")
    }
    if (-not [string]::IsNullOrWhiteSpace($buildOutputText)) {
        Write-Host $buildOutputText
    }

    foreach ($fileName in $ExpressionMenuNormalizerRequiredFileNames) {
        $requiredPath = Join-Path $buildOutputRoot $fileName
        if (-not (Test-Path -LiteralPath $requiredPath -PathType Leaf)) {
            throw (
                "ExpressionMenuNormalizer build output is incomplete. Missing required file: " +
                "$requiredPath")
        }
        if ((Get-Item -LiteralPath $requiredPath).Length -le 0) {
            throw "ExpressionMenuNormalizer build output is empty: $requiredPath"
        }
    }

    $assetsToolsPath = Join-Path $buildOutputRoot "AssetsTools.NET.dll"
    $assetsToolsUnsignedHash = Get-Sha256HexLower -Path $assetsToolsPath
    if ($assetsToolsUnsignedHash -ne $ExpressionMenuNormalizerAssetsToolsUnsignedSha256) {
        throw (
            "ExpressionMenuNormalizer build did not produce the pinned official " +
            "AssetsTools.NET $ExpressionMenuNormalizerAssetsToolsVersion DLL. " +
            "Expected SHA-256 $ExpressionMenuNormalizerAssetsToolsUnsignedSha256, " +
            "found $assetsToolsUnsignedHash.")
    }

    foreach ($runtimeFileName in $ExpressionMenuNormalizerUnsignedRuntimeSha256.Keys) {
        $runtimePath = Join-Path $buildOutputRoot $runtimeFileName
        $runtimeHash = Get-Sha256HexLower -Path $runtimePath
        $expectedRuntimeHash =
            $ExpressionMenuNormalizerUnsignedRuntimeSha256[$runtimeFileName]
        if ($runtimeHash -ne $expectedRuntimeHash) {
            throw (
                "ExpressionMenuNormalizer runtime dependency SHA-256 mismatch: " +
                "$runtimeFileName. Expected $expectedRuntimeHash, found $runtimeHash.")
        }
    }

    $classPackagePath = Join-Path $buildOutputRoot "class.tpk"
    $classPackageHash = Get-Sha256HexLower -Path $classPackagePath
    if ($classPackageHash -ne $ExpressionMenuNormalizerClassPackageSha256) {
        throw (
            "ExpressionMenuNormalizer class.tpk SHA-256 mismatch. " +
            "Expected $ExpressionMenuNormalizerClassPackageSha256, found $classPackageHash.")
    }

    $licensePath = Join-Path $buildOutputRoot "AssetsTools.NET.LICENSE.txt"
    $licenseText = Get-Content -LiteralPath $licensePath -Raw -Encoding UTF8
    if (-not $licenseText.Contains("MIT License") -or
        -not $licenseText.Contains("Copyright (c) 2020 nesrak1")) {
        throw "AssetsTools.NET license text does not match the required distribution notice: $licensePath"
    }

    $textureDecoderLicensePath = Join-Path `
        $buildOutputRoot `
        "AssetRipper.TextureDecoder.LICENSE.txt"
    $textureDecoderLicenseText = Get-Content `
        -LiteralPath $textureDecoderLicensePath `
        -Raw `
        -Encoding UTF8
    if (-not $textureDecoderLicenseText.Contains("MIT License") -or
        -not $textureDecoderLicenseText.Contains("Copyright (c) 2022 ds5678")) {
        throw (
            "AssetRipper.TextureDecoder license text does not match the " +
            "required distribution notice: $textureDecoderLicensePath")
    }

    $crunchLicensePath = Join-Path $buildOutputRoot "Crunch.LICENSE.txt"
    $crunchLicenseText = Get-Content `
        -LiteralPath $crunchLicensePath `
        -Raw `
        -Encoding UTF8
    if (-not $crunchLicenseText.Contains("ZLIB license") -or
        -not $crunchLicenseText.Contains("Copyright (c) 2019 Perfare")) {
        throw (
            "Unity Crunch license text does not match the required " +
            "distribution notice: $crunchLicensePath")
    }

    $runtimeLicensePath = Join-Path `
        $buildOutputRoot `
        "RuntimeDependencies.LICENSE.txt"
    $runtimeLicenseText = Get-Content `
        -LiteralPath $runtimeLicensePath `
        -Raw `
        -Encoding UTF8
    if (-not $runtimeLicenseText.Contains("MIT License") -or
        -not $runtimeLicenseText.Contains("Copyright (c) Microsoft Corporation")) {
        throw (
            "Runtime dependency license text does not match the required " +
            "distribution notice: $runtimeLicensePath")
    }

    $recognizedBuildFiles = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($name in @(
            $ExpressionMenuNormalizerRequiredFileNames +
            $ExpressionMenuNormalizerOptionalFileNames)) {
        [void]$recognizedBuildFiles.Add($name)
    }
    $fullBuildOutputRoot = ConvertTo-FullPath $buildOutputRoot
    $unexpectedRuntimeFiles = @(
        Get-ChildItem -LiteralPath $buildOutputRoot -File -Recurse -Force |
            Where-Object {
                $isRuntimeFile = $_.Extension -in @(".exe", ".dll", ".config", ".json", ".tpk")
                $isAtContractRoot = [string]::Equals(
                    (ConvertTo-FullPath $_.DirectoryName),
                    $fullBuildOutputRoot,
                    [StringComparison]::OrdinalIgnoreCase)
                $isRuntimeFile -and
                    (-not $isAtContractRoot -or -not $recognizedBuildFiles.Contains($_.Name))
            }
    )
    if ($unexpectedRuntimeFiles.Count -ne 0) {
        throw (
            "ExpressionMenuNormalizer produced unrecognized runtime files. " +
            "Update the fixed packaging contract before release: " +
            ($unexpectedRuntimeFiles.FullName -join ", "))
    }

    foreach ($fileName in $ExpressionMenuNormalizerSignedFileNames) {
        $path = Join-Path $buildOutputRoot $fileName
        # 署名コマンドの標準出力を、戻り値のpayloadレポートへ混入させません。
        Invoke-CodeSign -Path $path -Context $Context | Out-Null
        Test-CodeSignature -Path $path -Context $Context
    }

    $payloadNames = New-Object System.Collections.Generic.List[string]
    foreach ($fileName in $ExpressionMenuNormalizerRequiredFileNames) {
        [void]$payloadNames.Add($fileName)
    }
    foreach ($fileName in $ExpressionMenuNormalizerOptionalFileNames) {
        if (Test-Path -LiteralPath (Join-Path $buildOutputRoot $fileName) -PathType Leaf) {
            [void]$payloadNames.Add($fileName)
        }
    }

    $sourceFileReports = New-Object System.Collections.Generic.List[object]
    foreach ($fileName in $payloadNames) {
        [void]$sourceFileReports.Add(
            (Get-ExpressionMenuNormalizerFileReport `
                -RootPath $buildOutputRoot `
                -FileName $fileName))
    }

    Ensure-Directory $ExpressionMenuNormalizerStageRoot
    foreach ($fileName in $payloadNames) {
        Copy-Item `
            -LiteralPath (Join-Path $buildOutputRoot $fileName) `
            -Destination (Join-Path $ExpressionMenuNormalizerStageRoot $fileName) `
            -Force
    }

    $manifestLines = New-Object System.Collections.Generic.List[string]
    [void]$manifestLines.Add("# AvatarRecovery ExpressionMenuNormalizer payload SHA-256")
    foreach ($fileReport in @($sourceFileReports.ToArray()) | Sort-Object Name) {
        [void]$manifestLines.Add("$($fileReport.SHA256)  $($fileReport.Name)")
    }
    Write-TextUtf8NoBom `
        -Path (Join-Path $ExpressionMenuNormalizerStageRoot $ExpressionMenuNormalizerManifestFileName) `
        -Value (($manifestLines -join "`n") + "`n")

    $stagedFileReports = New-Object System.Collections.Generic.List[object]
    foreach ($fileName in @($payloadNames.ToArray()) + @($ExpressionMenuNormalizerManifestFileName)) {
        [void]$stagedFileReports.Add(
            (Get-ExpressionMenuNormalizerFileReport `
                -RootPath $ExpressionMenuNormalizerStageRoot `
                -FileName $fileName))
    }

    $report = [PSCustomObject]@{
        ProjectPath = ConvertTo-FullPath $ExpressionMenuNormalizerProjectPath
        TargetFramework = $ExpressionMenuNormalizerTargetFramework
        Configuration = $ExpressionMenuNormalizerConfiguration
        StageRoot = ConvertTo-FullPath $ExpressionMenuNormalizerStageRoot
        RequiredFileNames = @($ExpressionMenuNormalizerRequiredFileNames)
        OptionalFileNamesIncluded = @(
            $payloadNames |
                Where-Object { $ExpressionMenuNormalizerOptionalFileNames -contains $_ }
        )
        SignedFileNames = @($ExpressionMenuNormalizerSignedFileNames)
        Files = @($stagedFileReports.ToArray())
    }

    Write-ExpressionMenuNormalizerIntegritySource `
        -ExpectedReport $report

    Test-ExpressionMenuNormalizerPackageDirectory `
        -RootPath $ExpressionMenuNormalizerStageRoot `
        -ExpectedReport $report `
        -Context $Context

    Write-Host (
        "ExpressionMenuNormalizer staged: " +
        "$($report.Files.Count) files -> $ExpressionMenuNormalizerStageRoot")
    return $report
}

function Invoke-TextureArrayPayloadBuildAndStage {
    param([Parameter(Mandatory = $true)]$Context)

    $sourceRoot = Join-Path $SourcePackageRoot "Tools~\TextureArrayLayoutTool"
    $hasRust = Test-Path -LiteralPath (Join-Path $sourceRoot "png-repack-worker.exe") -PathType Leaf
    $hasPngcs = Test-Path -LiteralPath (Join-Path $sourceRoot "Hjg.Pngcs.dll") -PathType Leaf
    if (-not $hasRust -and -not $hasPngcs) {
        if ($RequireTextureArrayPayload) {
            throw "Declared Rust texture candidate is missing its required worker payload."
        }
        return [PSCustomObject]@{ Enabled = $false; Files = @(); SignedFileNames = @() }
    }

    # 新ワーカーを含む候補だけに、独立した署名・同梱契約を適用します。
    if (-not (Test-Path -LiteralPath $TextureArrayPayloadModulePath -PathType Leaf)) {
        throw "Texture payload build module was not found."
    }
    Import-Module $TextureArrayPayloadModulePath -Force
    $cargoLock = if ([string]::IsNullOrWhiteSpace($TextureArrayRustCargoLock)) {
        Join-Path $ReleaseRoot "RustWorker\Cargo.lock"
    } else { ConvertTo-FullPath $TextureArrayRustCargoLock }
    $registryRoot = if (-not [string]::IsNullOrWhiteSpace($TextureArrayRustRegistryRoot)) {
        ConvertTo-FullPath $TextureArrayRustRegistryRoot
    } elseif (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) {
        Join-Path $env:CARGO_HOME "registry\src"
    } else {
        throw "Set -TextureArrayRustRegistryRoot to the isolated Cargo registry source."
    }
    $stageRoot = Join-Path $ProtectionRoot ("texture-array-payload-" + [Guid]::NewGuid().ToString("N"))
    $toolchainRoot = if (-not [string]::IsNullOrWhiteSpace($TextureArrayRustToolchainRoot)) {
        ConvertTo-FullPath $TextureArrayRustToolchainRoot
    } else {
        $cargoHome = [IO.Directory]::GetParent([IO.Directory]::GetParent($registryRoot).FullName).FullName
        $isolatedToolchainRoot = [IO.Directory]::GetParent($cargoHome).FullName
        Join-Path $isolatedToolchainRoot "rustup\toolchains\1.99.1-x86_64-pc-windows-msvc"
    }
    $signFile = { param($Path, $SigningContext) Invoke-CodeSign -Path $Path -Context $SigningContext }
    $verifySignature = { param($Path, $SigningContext) Test-CodeSignature -Path $Path -Context $SigningContext }
    $report = New-TextureArrayPayloadStage -InputRoot $sourceRoot -StageRoot $stageRoot `
        -CargoLockPath $cargoLock -RegistryRoot $registryRoot -RustToolchainRoot $toolchainRoot -SignFile $signFile `
        -VerifySignature $verifySignature -Context $Context `
        -ForbiddenPathTokens @([Environment]::GetFolderPath('UserProfile'), $RepoRoot)
    foreach ($file in $report.Files) {
        Copy-Item -LiteralPath (Join-Path $stageRoot $file.Name) -Destination (Join-Path $sourceRoot $file.Name) -Force
    }
    Test-TextureArrayPayloadDirectory -Root $sourceRoot -ExpectedReport $report -VerifySignature $verifySignature -Context $Context
    foreach ($name in $report.SignedFileNames) {
        Save-CodeSignatureReport -Path (Join-Path $sourceRoot $name) `
            -ReportName ("signature-texture-array-" + $name + "-$Version.json") -Context $Context
    }
    $reportPath = Join-Path $PrivateBackupRoot "texture-array-payload-$Version.json"
    $report | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $reportPath -Encoding UTF8
    Copy-Item -LiteralPath $reportPath -Destination $LocalPrivateBackupRoot -Force
    Write-Host "Texture payload staged and verified: $($report.Files.Count) files."
    return $report
}

function Test-IsBundledWorkerSdkEntry {
    param([Parameter(Mandatory = $true)][string]$EntryName)

    if (-not $SupportsBundledWorkerSdk) {
        return $false
    }

    $normalizedName = $EntryName.Replace('\', '/')
    $segments = $normalizedName.Split(
        [char[]]@('/'),
        [System.StringSplitOptions]::None)
    if ($segments.Count -lt 7 -or
        @($segments | Where-Object { $_ -in @("", ".", "..") }).Count -gt 0 -or
        $segments[0] -cne "Editor" -or
        $segments[1] -cne "HotSwap" -or
        $segments[3] -cne "WorkerTemplate~" -or
        $segments[4] -cne "Packages") {
        return $false
    }

    $allowedPackageIds = if ($segments[2] -ceq "HotSwap_Avtr") {
        @("com.vrchat.avatars", "com.vrchat.base", "com.vrchat.core.vpm-resolver")
    }
    elseif ($segments[2] -ceq "HotSwap_wrld") {
        @("com.vrchat.base", "com.vrchat.core.vpm-resolver", "com.vrchat.worlds")
    }
    else {
        @()
    }

    return ($allowedPackageIds -ccontains $segments[5])
}

function Test-PackageZip {
    param(
        [Parameter(Mandatory = $true)][string]$ZipPath,
        [Parameter(Mandatory = $true)]$ExpressionMenuNormalizerReport
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        if ($RequiresHotSwapRemoval) {
            $hotSwapEntries = @($archive.Entries | Where-Object {
                $normalizedName = $_.FullName.Replace('\', '/')
                [string]::Equals(
                    $normalizedName,
                    "Editor/HotSwap",
                    [StringComparison]::OrdinalIgnoreCase) -or
                [string]::Equals(
                    $normalizedName,
                    "Editor/HotSwap.meta",
                    [StringComparison]::OrdinalIgnoreCase) -or
                $normalizedName.StartsWith(
                    "Editor/HotSwap/",
                    [StringComparison]::OrdinalIgnoreCase)
            })
            if ($hotSwapEntries.Count -gt 0) {
                throw (
                    "HotSwapを分離したバージョンの配布 zip にHotSwap entryがあります: " +
                    ($hotSwapEntries.FullName -join ', '))
            }
        }

        $blocked = $archive.Entries |
            Where-Object {
                $normalizedName = $_.FullName.Replace('\', '/')
                $isBundledWorkerSdkEntry = Test-IsBundledWorkerSdkEntry -EntryName $normalizedName
                $isBlockedSourceOrReport = (
                    $normalizedName -match '(?i)\.cs$' -or
                    $normalizedName -match '(?i)(mapping|rename|report)') -and
                    -not $isBundledWorkerSdkEntry

                $isBlockedSourceOrReport -or
                $normalizedName -match '(?i)\.(pdb|mdb)$' -or
                $normalizedName -match '(?i)\.(pfx|p12|pvk|key|snk|pem|map)$' -or
                $normalizedName -match '(?i)obfuscar'
            }

        if ($blocked) {
            throw "配布 zip に含めてはいけないファイルがあります: $($blocked.FullName -join ', ')"
        }

        $runtimeSidecarEntryName = "Editor/$RuntimeIntegritySidecarFileName"
        $runtimeSidecarMetaEntryName = "$runtimeSidecarEntryName.meta"
        $runtimeSidecarEntries = @($archive.Entries | Where-Object {
            [string]::Equals(
                $_.FullName.Replace('\', '/'),
                $runtimeSidecarEntryName,
                [StringComparison]::Ordinal)
        })
        $runtimeSidecarMetaEntries = @($archive.Entries | Where-Object {
            [string]::Equals(
                $_.FullName.Replace('\', '/'),
                $runtimeSidecarMetaEntryName,
                [StringComparison]::Ordinal)
        })
        if ($runtimeSidecarEntries.Count -gt 1 -or
            $runtimeSidecarMetaEntries.Count -gt 1 -or
            (($runtimeSidecarEntries.Count -eq 1) -ne
                ($runtimeSidecarMetaEntries.Count -eq 1))) {
            throw (
                "配布 zip の runtime sidecar と Unity metadata が対応していません: " +
                "$runtimeSidecarEntryName / $runtimeSidecarMetaEntryName")
        }

        foreach ($entry in $archive.Entries) {
            if ($entry.Length -gt 1048576 -or [string]::IsNullOrWhiteSpace($entry.Name)) {
                continue
            }

            $stream = $entry.Open()
            try {
                $reader = [System.IO.StreamReader]::new($stream)
                try {
                    $text = $reader.ReadToEnd()
                    if ($text -match '-----BEGIN [A-Z ]*PRIVATE KEY-----') {
                        throw "配布 zip 内に秘密鍵本文が含まれています: $($entry.FullName)"
                    }
                }
                finally {
                    $reader.Dispose()
                }
            }
            finally {
                $stream.Dispose()
            }
        }

        $normalizerPrefix = "Tools~/ExpressionMenuNormalizer/"
        $normalizerEntries = @(
            $archive.Entries |
                ForEach-Object {
                    $normalizedName = $_.FullName.Replace('\', '/')
                    if ($normalizedName.StartsWith($normalizerPrefix, [StringComparison]::Ordinal) -and
                        -not [string]::IsNullOrWhiteSpace($_.Name)) {
                        [PSCustomObject]@{
                            Entry = $_
                            NormalizedName = $normalizedName
                        }
                    }
                }
        )
        $expectedNormalizerFiles = @($ExpressionMenuNormalizerReport.Files)
        if ($normalizerEntries.Count -ne $expectedNormalizerFiles.Count) {
            throw (
                "配布 zip の ExpressionMenuNormalizer ファイル数が一致しません。Expected " +
                "$($expectedNormalizerFiles.Count), found $($normalizerEntries.Count): " +
                ($normalizerEntries.NormalizedName -join ", "))
        }

        $entryMap = @{}
        foreach ($entryRecord in $normalizerEntries) {
            if ($entryMap.ContainsKey($entryRecord.NormalizedName)) {
                throw "配布 zip に重複した ExpressionMenuNormalizer entry があります: $($entryRecord.NormalizedName)"
            }
            $entryMap[$entryRecord.NormalizedName] = $entryRecord.Entry
        }

        foreach ($expectedFile in $expectedNormalizerFiles) {
            $expectedEntryName = "$normalizerPrefix$($expectedFile.Name)"
            if (-not $entryMap.ContainsKey($expectedEntryName)) {
                throw "配布 zip に ExpressionMenuNormalizer 必須ファイルがありません: $expectedEntryName"
            }

            $entry = $entryMap[$expectedEntryName]
            if ([long]$entry.Length -ne [long]$expectedFile.Length) {
                throw "配布 zip の ExpressionMenuNormalizer file length mismatch: $expectedEntryName"
            }

            $stream = $entry.Open()
            try {
                $entryHash = Get-StreamSha256HexLower -Stream $stream
            }
            finally {
                $stream.Dispose()
            }
            if ($entryHash -ne $expectedFile.SHA256) {
                throw "配布 zip の ExpressionMenuNormalizer SHA-256 mismatch: $expectedEntryName"
            }
        }
    }
    finally {
        $archive.Dispose()
    }
}

function Test-PublicFileForSecrets {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$SecretValue = ""
    )

    $fileName = [System.IO.Path]::GetFileName($Path)
    if ($fileName -match '(?i)\.(pfx|p12|pvk|key|snk)$') {
        throw "公開禁止の秘密鍵/証明書秘密情報ファイルです: $Path"
    }

    $bytes = [System.IO.File]::ReadAllBytes((ConvertTo-FullPath $Path))
    $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
    $unicodeEven = [System.Text.Encoding]::Unicode.GetString($bytes)
    $unicodeOdd = if ($bytes.Length -gt 1) {
        [System.Text.Encoding]::Unicode.GetString($bytes, 1, $bytes.Length - 1)
    } else {
        ""
    }
    $unicode = "$unicodeEven`n$unicodeOdd"
    if ($ascii -match '-----BEGIN [A-Z ]*PRIVATE KEY-----' -or
        $unicode -match '-----BEGIN [A-Z ]*PRIVATE KEY-----') {
        throw "公開禁止の秘密鍵本文が含まれています: $Path"
    }

    if (-not [string]::IsNullOrEmpty($SecretValue)) {
        if ($ascii.Contains($SecretValue) -or $unicode.Contains($SecretValue)) {
            throw "公開禁止の秘密情報値が含まれています: $Path"
        }
    }
}

function Test-PublicReleaseSecrets {
    $paths = New-Object System.Collections.Generic.List[string]
    foreach ($filePath in @(
        (Join-Path $RepoRoot "index.json"),
        (Join-Path $RepoRoot "index.json.sig")
    )) {
        if (Test-Path -LiteralPath $filePath) {
            [void]$paths.Add($filePath)
        }
    }

    foreach ($directoryPath in @(
        (Join-Path $RepoRoot "packages"),
        (Join-Path $RepoRoot "checksums"),
        (Join-Path $RepoRoot "certificates")
    )) {
        if (Test-Path -LiteralPath $directoryPath) {
            Get-ChildItem -LiteralPath $directoryPath -File -Recurse |
                ForEach-Object { [void]$paths.Add($_.FullName) }
        }
    }

    $codeSigningPassword = Get-CodeSigningPassword
    foreach ($path in $paths) {
        Test-PublicFileForSecrets -Path $path -SecretValue $codeSigningPassword
    }
}

function Get-UnityVersionLabel {
    $match = [regex]::Match($UnityExe, '\\Editor\\([^\\]+)\\Editor\\Unity\.exe$', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if ($match.Success) {
        return $match.Groups[1].Value
    }

    if ($UnityCompileMode -eq "GuiReceipt") {
        throw "GUI receipt mode cannot determine Unity version from UnityExe path. The Unity CLI fallback is disabled."
    }

    try {
        $versionOutput = & $UnityExe -version 2>$null | Select-Object -First 1
        if (-not [string]::IsNullOrWhiteSpace($versionOutput)) {
            return [string]$versionOutput
        }
    }
    catch {
        return ""
    }

    return ""
}

function Get-BuildEnvironmentReport {
    Ensure-MonoCecilLoaded

    $gitCommit = git -C $RepoRoot rev-parse HEAD 2>$null
    $gitBranch = git -C $RepoRoot rev-parse --abbrev-ref HEAD 2>$null
    $gitDirty = ((git -C $RepoRoot status --porcelain 2>$null | Measure-Object).Count -gt 0)
    $dotNetVersion = try {
        [System.Runtime.InteropServices.RuntimeInformation]::FrameworkDescription
    }
    catch {
        [Environment]::Version.ToString()
    }

    return [PSCustomObject]@{
        MachineName = [Environment]::MachineName
        OSVersion = [Environment]::OSVersion.VersionString
        ProcessorArchitecture = [Environment]::GetEnvironmentVariable("PROCESSOR_ARCHITECTURE")
        DotNetVersion = $dotNetVersion
        PowerShellVersion = $PSVersionTable.PSVersion.ToString()
        UnityVersion = Get-UnityVersionLabel
        ObfuscarVersion = $ObfuscarToolVersion
        MonoCecilVersion = ([Mono.Cecil.AssemblyDefinition].Assembly.GetName().Version.ToString())
        BuildTimestampUtc = [DateTime]::UtcNow.ToString("o")
        TimeZone = [TimeZoneInfo]::Local.Id
        CI = if ($env:CI) { $true } else { $false }
        GitCommit = if ($gitCommit) { [string]$gitCommit } else { "" }
        GitBranch = if ($gitBranch) { [string]$gitBranch } else { "" }
        GitDirty = $gitDirty
    }
}

function Write-ProtectionBuildReport {
    param(
        [Parameter(Mandatory = $true)][object]$Scan,
        [Parameter(Mandatory = $true)][object]$PublicApiReport,
        [Parameter(Mandatory = $true)][object]$BuildMetadataSanitizationReport,
        [Parameter(Mandatory = $true)][object]$StringHidingProbeReport,
        [Parameter(Mandatory = $true)][object]$RuntimeIntegritySourceReport,
        [Parameter(Mandatory = $true)][object]$RuntimeIntegrityInjectionReport,
        [Parameter(Mandatory = $true)][object]$AntiDebugReport,
        [Parameter(Mandatory = $true)][object]$StringEncryptionReport,
        [Parameter(Mandatory = $true)][object]$HideStringsImpactReport,
        [Parameter(Mandatory = $true)][object]$LiteralContractReport,
        [Parameter(Mandatory = $true)][object]$AntiDecompileReport,
        [Parameter(Mandatory = $true)][object]$BranchSanitizationReport,
        [Parameter(Mandatory = $true)][object]$RuntimeIntegritySidecarReport,
        [Parameter(Mandatory = $true)][object]$ControlFlowObfuscationReport,
        [Parameter(Mandatory = $true)][object]$ExpressionMenuNormalizerReport,
        [object]$TextureArrayPayloadReport = $null,
        [Parameter(Mandatory = $true)][string]$InputDll,
        [Parameter(Mandatory = $true)][string]$ObfuscatedDll,
        [Parameter(Mandatory = $true)][string]$SignedDll,
        [Parameter(Mandatory = $true)][string]$ZipPath,
        [Parameter(Mandatory = $true)][string]$ChecksumPath,
        [Parameter(Mandatory = $true)][string]$ObfuscarConfigPath,
        [Parameter(Mandatory = $true)][object]$CodeSigningContext
    )

    $zipHash = (Get-FileHash -LiteralPath $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $checksumText = Get-Content -LiteralPath $ChecksumPath -Raw
    $index = Get-Content -LiteralPath (Join-Path $RepoRoot "index.json") -Raw | ConvertFrom-Json
    $packageEntry = $index.packages.PSObject.Properties[$PackageId].Value
    $indexZipHash = $packageEntry.versions.PSObject.Properties[$Version].Value.zipSHA256
    $signature = Get-AuthenticodeSignature -LiteralPath $SignedDll
    $skipRuleCount = @(Select-String -LiteralPath $ObfuscarConfigPath -Pattern '<Skip' -ErrorAction SilentlyContinue).Count

    $report = [PSCustomObject]@{
        Version = $Version
        GeneratedAt = (Get-Date).ToString("o")
        Pipeline = @(
            "ExpressionMenuNormalizerNet48Build",
            "ExpressionMenuNormalizerAuthenticodeSign",
            "ExpressionMenuNormalizerStageAndHashVerify",
            "UnityCompile",
            "BuildOnlyMetadataRemoval",
            "StringHidingProbeRemoval",
            "PreObfuscarCoreLibRepair",
            "PublicApiAllowlist",
            "InProcessRuntimeIntegrityGuardRetired",
            "AntiDebugRetired",
            "CecilControlFlowObfuscation",
            "AntiDecompileMetadata",
            "Obfuscar",
            "CecilStringEncryptionRetired",
            "HideStringsImpactScan",
            "CoreLibReferenceRepair",
            "BranchSanitization",
            "UnityEditorWindowFieldCollisionCheck",
            "UnitySerializedFieldCollisionCheck",
            "LeakCheck",
            "AuthenticodeSign",
            "SignatureVerify",
            "ExternalDistributionIntegritySidecar",
            "PublicLiteralContract",
            "Zip",
            "ZipContentCheck",
            "ExpressionMenuNormalizerZipHashVerify",
            "Checksum",
            "VpmIndex",
            "DetachedSignatures",
            "PublicSecretScan"
        )
        Obfuscar = [PSCustomObject]@{
            KeepPublicApi = $true
            HidePrivateApi = $true
            HideStrings = $false
            StringProtectionProvider = if ($EnableCecilStringEncryption -and -not $DisableCecilStringEncryption) { "CecilStringEncryption" } else { "None" }
            HideStringsImpactManagedBy = $HideStringsImpactReport.ManagedBy
            RenameProperties = $false
            RenameEvents = $false
            UseUnicodeNames = $false
            SuppressIldasm = $true
            ExclusionRuleCount = $skipRuleCount
        }
        BuildEnvironment = Get-BuildEnvironmentReport
        GuiCompilation = if ($UnityCompileMode -eq "GuiReceipt") {
            [PSCustomObject]@{ Resumed = $ResumeGuiCompile; RequestNonce = $guiCompileRequest.Data.RequestNonce
                AssemblyResult = $guiCompileReceipt.AssemblyResult; ReceiptPath = $guiCompileReceipt.ReceiptPath }
        } else { $null }
        BuildMetadataSanitization = $BuildMetadataSanitizationReport
        StringHidingProbe = $StringHidingProbeReport
        ControlFlowObfuscation = $ControlFlowObfuscationReport
        AntiDebug = $AntiDebugReport
        StringEncryption = $StringEncryptionReport
        HideStringsImpact = $HideStringsImpactReport
        LiteralContract = $LiteralContractReport
        AntiDecompile = $AntiDecompileReport
        BranchSanitization = $BranchSanitizationReport
        ExpressionMenuNormalizer = $ExpressionMenuNormalizerReport
        TextureArrayPayload = $TextureArrayPayloadReport
        Metrics = [PSCustomObject]@{
            InputDllSize = (Get-Item -LiteralPath $InputDll).Length
            ObfuscatedDllSize = (Get-Item -LiteralPath $ObfuscatedDll).Length
            SignedDllSize = (Get-Item -LiteralPath $SignedDll).Length
            PublicTypeCount = $PublicApiReport.PublicTypeCount
            PublicMethodCount = $PublicApiReport.PublicMethodCount
            NonPublicTypeCount = $PublicApiReport.NonPublicTypeCount
            AttributeUsageCount = @($Scan.AttributeUsages).Count
            ReflectionUsageCount = @($Scan.ReflectionHits).Count
            EditorPrefsUsageCount = @($Scan.EditorPrefsHits).Count
            SerializationUsageCount = @($Scan.SerializedObjectHits).Count
            EnumToStringUsageCount = @($Scan.EnumToStringHits).Count
            UiToolkitNameReferenceCount = @($Scan.UiToolkitNameHits).Count
        }
        PublicApi = $PublicApiReport.PublicTypes
        Integrity = [PSCustomObject]@{
            ZipSHA256 = $zipHash
            ChecksumContainsZipSHA256 = $checksumText.Contains($zipHash)
            IndexZipSHA256 = $indexZipHash
            IndexMatchesZipSHA256 = ($indexZipHash -eq $zipHash)
            ChecksumSignature = "Created"
            ZipSignature = "Created"
            IndexSignature = "Created"
        }
        Authenticode = [PSCustomObject]@{
            Status = [string]$signature.Status
            SigningMode = $SigningMode
            CertificateContextMode = $CodeSigningContext.Mode
            SignerSubject = if ($signature.SignerCertificate) { $signature.SignerCertificate.Subject } else { "" }
            SignerThumbprint = if ($signature.SignerCertificate) { ($signature.SignerCertificate.Thumbprint -replace '\s', '').ToUpperInvariant() } else { "" }
            ExpectedThumbprint = $CodeSigningContext.ExpectedThumbprint
            SignPathExpectedThumbprint = if ($SigningMode -eq "SignPath") { (($SignPathExpectedCertificateThumbprint -replace '\s', '').ToUpperInvariant()) } else { "" }
        }
        RuntimeIntegrity = [PSCustomObject]@{
            Source = $RuntimeIntegritySourceReport
            Injection = $RuntimeIntegrityInjectionReport
            Sidecar = $RuntimeIntegritySidecarReport
        }
        LeakChecks = [PSCustomObject]@{
            StringHidingProbePlaintextAbsent = $true
            HideStringsImpactSensitivePlaintextScan = "Passed"
            PfxOrP12PublicFileScan = "Passed"
            PrivateKeyPublicFileScan = "Passed"
            CodeSigningPasswordPublicFileScan = "Passed"
        }
    }

    $reportPath = Join-Path $PrivateBackupRoot "protection-build-report-$Version.json"
    $report | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $reportPath -Encoding UTF8
    Copy-Item -LiteralPath $reportPath -Destination $LocalPrivateBackupRoot -Force
}

function Invoke-UnityCompile {
    param([Parameter(Mandatory = $true)][string]$UnityProjectRoot)

    if ($UnityCompileMode -ne "Batch") {
        throw "GUI receipt mode must not launch Unity through the command line."
    }

    $logPath = Join-Path $ProtectionRoot "unity-compile-$Version.log"
    $argumentList = @(
        "-batchmode",
        "-quit",
        "-projectPath",
        "`"$UnityProjectRoot`"",
        "-logFile",
        "`"$logPath`""
    )
    $process = Start-Process -FilePath $UnityExe -ArgumentList $argumentList -Wait -PassThru -WindowStyle Hidden
    $exitCode = $process.ExitCode
    $logText = if (Test-Path $logPath) { Get-Content -LiteralPath $logPath -Raw } else { "" }
    if ($exitCode -ne 0 -or $logText -match 'error CS|Compilation failed|Scripts have compiler errors|Package Manager.*Error|Unhandled Exception') {
        throw "Unity compile failed. Log: $logPath"
    }

    return $logPath
}

function Initialize-CompileProject {
    if ($SkipUnityCompile -and (Test-Path $CompileProjectRoot)) {
        return
    }

    Assert-UnderPath -Path $CompileProjectRoot -ParentPath $CompileProjectAllowedRoot
    $fullCompileProjectRoot = (ConvertTo-FullPath $CompileProjectRoot).TrimEnd('\', '/')
    $fullCompileProjectSeedRoot = (ConvertTo-FullPath $CompileProjectSeedRoot).TrimEnd('\', '/')
    if ([string]::Equals(
            $fullCompileProjectRoot,
            $fullCompileProjectSeedRoot,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Unity compile target and seed project must be different: $fullCompileProjectRoot"
    }
    if (-not (Test-Path -LiteralPath $CompileProjectSeedRoot -PathType Container)) {
        throw "Unity compile seed project was not found: $CompileProjectSeedRoot"
    }

    foreach ($requiredDirectory in @("Packages", "ProjectSettings", "Assets")) {
        $requiredPath = Join-Path $CompileProjectSeedRoot $requiredDirectory
        if (-not (Test-Path -LiteralPath $requiredPath -PathType Container)) {
            throw "Unity compile seed directory was not found: $requiredPath"
        }
    }

    Remove-SafeDirectory -Path $CompileProjectRoot -ParentPath $CompileProjectAllowedRoot
    Ensure-Directory $CompileProjectRoot
    Copy-Item -LiteralPath (Join-Path $CompileProjectSeedRoot "Packages") -Destination $CompileProjectRoot -Recurse -Force
    Copy-Item -LiteralPath (Join-Path $CompileProjectSeedRoot "ProjectSettings") -Destination $CompileProjectRoot -Recurse -Force
    Copy-Item -LiteralPath (Join-Path $CompileProjectSeedRoot "Assets") -Destination $CompileProjectRoot -Recurse -Force

    $targetPackage = Join-Path $CompileProjectRoot "Packages\$PackageId"
    if (Test-Path $targetPackage) {
        Remove-Item -LiteralPath $targetPackage -Recurse -Force
    }
    Copy-Item -LiteralPath $SourcePackageRoot -Destination $targetPackage -Recurse -Force

    # Unity/Bee は PDB 出力を前提にするため、csc.rsp で debug を無効化しない。
    # 配布前の DLL からソースドキュメント文字列を別工程で除去する。
    $cscRsp = Join-Path $CompileProjectRoot "Assets\csc.rsp"
    if (Test-Path $cscRsp) {
        Remove-Item -LiteralPath $cscRsp -Force
    }
}

function Initialize-ProjectPackage {
    $editorDir = Join-Path $ProjectPackageRoot "Editor"
    Ensure-Directory $editorDir
    Get-ChildItem -LiteralPath $ProjectPackageRoot -Force |
        Where-Object { $_.Name -ne "Editor" } |
        Remove-Item -Recurse -Force

    foreach ($item in Get-ChildItem -LiteralPath $SourcePackageRoot -Force) {
        if ($item.Name -eq "Editor") {
            continue
        }
        Copy-Item -LiteralPath $item.FullName -Destination $ProjectPackageRoot -Recurse -Force
    }

    $previousProjectEditorRoot = Join-Path `
        $WorkRoot `
        "Release$($PreviousVersion.Replace('.', ''))\ProjectRoot\Packages\$PackageId\Editor"
    $metadataContracts = @(
        [PSCustomObject]@{
            SourcePath = Join-Path $previousProjectEditorRoot "$AssemblyFileName.meta"
            DestinationPath = Join-Path $editorDir "$AssemblyFileName.meta"
            EntryName = "Editor/$AssemblyFileName.meta"
        },
        [PSCustomObject]@{
            SourcePath = Join-Path $previousProjectEditorRoot "$RuntimeIntegritySidecarFileName.meta"
            DestinationPath = Join-Path $editorDir "$RuntimeIntegritySidecarFileName.meta"
            EntryName = "Editor/$RuntimeIntegritySidecarFileName.meta"
            FallbackPath = Join-Path $RepoRoot "Build\RuntimeIntegritySidecar.meta"
        }
    )
    $missingMetadata = New-Object System.Collections.Generic.List[object]
    foreach ($metadataContract in $metadataContracts) {
        if (Test-Path -LiteralPath $metadataContract.SourcePath -PathType Leaf) {
            Copy-Item `
                -LiteralPath $metadataContract.SourcePath `
                -Destination $metadataContract.DestinationPath `
                -Force
            continue
        }

        [void]$missingMetadata.Add($metadataContract)
    }
    if ($missingMetadata.Count -eq 0) {
        return
    }

    # 再現可能な公開ビルドでは、直前バージョンの公開ZIPから同じUnity GUIDを継承する。
    $previousZipPath = Join-Path $RepoRoot "packages\$PackageId-$PreviousVersion.zip"
    if (-not (Test-Path -LiteralPath $previousZipPath -PathType Leaf)) {
        throw (
            "Previous Unity metadata was not found in the work tree or published package: " +
            (($missingMetadata.SourcePath) -join ", ") +
            " / $previousZipPath")
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead((ConvertTo-FullPath $previousZipPath))
    try {
        foreach ($metadataContract in $missingMetadata) {
            $matchingEntries = @($archive.Entries | Where-Object {
                [string]::Equals(
                    $_.FullName.Replace('\', '/'),
                    $metadataContract.EntryName,
                    [StringComparison]::Ordinal)
            })
            if ($matchingEntries.Count -eq 0 -and
                $metadataContract.PSObject.Properties.Name -contains "FallbackPath" -and
                (Test-Path -LiteralPath $metadataContract.FallbackPath -PathType Leaf)) {
                # 補助ファイルが存在しない旧版から更新するときは、公開済みGUIDを継承する。
                Copy-Item `
                    -LiteralPath $metadataContract.FallbackPath `
                    -Destination $metadataContract.DestinationPath `
                    -Force
                continue
            }
            if ($matchingEntries.Count -ne 1) {
                throw (
                    "Previous package must contain exactly one Unity metadata entry: " +
                    $metadataContract.EntryName)
            }
            if ($matchingEntries[0].Length -le 0 -or $matchingEntries[0].Length -gt 65536) {
                throw (
                    "Previous Unity metadata entry has an invalid size: " +
                    "$($metadataContract.EntryName) / $($matchingEntries[0].Length)")
            }

            $sourceStream = $matchingEntries[0].Open()
            try {
                $destinationStream = [System.IO.File]::Open(
                    $metadataContract.DestinationPath,
                    [System.IO.FileMode]::Create,
                    [System.IO.FileAccess]::Write,
                    [System.IO.FileShare]::None)
                try {
                    $sourceStream.CopyTo($destinationStream)
                }
                finally {
                    $destinationStream.Dispose()
                }
            }
            finally {
                $sourceStream.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }
}

if ($SkipUnityCompile) {
    throw (
        "-SkipUnityCompile cannot be used after ExpressionMenuNormalizer " +
        "payload hash embedding was enabled. The Unity DLL must be rebuilt " +
        "from the hashes generated in the same release run.")
}

if ($ResumeGuiCompile -and $UnityCompileMode -ne "GuiReceipt") {
    throw "ResumeGuiCompileReceiptPath requires UnityCompileMode GuiReceipt."
}
if ($UnityCompileMode -eq "GuiReceipt") {
    Import-Module $GuiUnityCompileModulePath -Force
    Assert-GuiUnityCompileProjectLocation -ProjectRoot $CompileProjectRoot -SeedRoot $CompileProjectSeedRoot
}

if ([string]::IsNullOrWhiteSpace($LiteralContractBaselinePath)) {
    $LiteralContractBaselinePath = Join-Path $RepoRoot "packages\$PackageId-$PreviousVersion.zip"
}
if (-not (Test-Path -LiteralPath $LiteralContractBaselinePath -PathType Leaf)) {
    throw "設定キー・SDK照合名の比較基準がありません。PreviousVersionまたはLiteralContractBaselinePathを確認してください。"
}
Import-Module $StringLiteralContractModulePath -Force
if (-not $ResumeGuiCompile) { Initialize-SourcePackage }
if ([string]::IsNullOrWhiteSpace($AssetRipperZip)) {
    throw (
        "AssetRipper ZIP must be specified with -AssetRipperZip or " +
        "AVATAR_RECOVERY_ASSETRIPPER_ZIP.")
}
if (-not (Test-Path -LiteralPath $AssetRipperStageScriptPath -PathType Leaf)) {
    throw "AssetRipper staging script was not found: $AssetRipperStageScriptPath"
}
if (-not $ResumeGuiCompile) {
    & powershell -NoProfile -ExecutionPolicy Bypass -File $AssetRipperStageScriptPath `
        -SourcePackageRoot $SourcePackageRoot `
        -AssetRipperZip $AssetRipperZip
    if ($LASTEXITCODE -ne 0) { throw "Bundled AssetRipper staging failed." }
}
else {
    foreach ($path in @($AssetRipperZip, (Join-Path $SourcePackageRoot 'Tools~\AssetRipper\AssetRipper.zip'))) {
        if ((Get-Sha256HexLower -Path $path) -cne $ExpectedAssetRipperZipSha256) {
            throw "GUI resume AssetRipper payload does not match the fixed distribution contract."
        }
    }
}
if (-not (Test-Path $UnityExe)) {
    throw "Unity executable was not found: $UnityExe"
}

$ObfuscarExe = Install-ObfuscarIfNeeded
Ensure-Directory $ProtectionRoot
Ensure-Directory $PrivateBackupRoot
Ensure-Directory $LocalPrivateBackupRoot
# 任意の比較基準が生成先と同じ場所でも、ビルド前の内容を固定します。
$literalBaselineSnapshotPath = Join-Path $PrivateBackupRoot ("literal-baseline-$Version" + [IO.Path]::GetExtension($LiteralContractBaselinePath))
if ($ResumeGuiCompile) {
    if (-not (Test-Path -LiteralPath $literalBaselineSnapshotPath -PathType Leaf) -or
        (Get-Sha256HexLower -Path $literalBaselineSnapshotPath) -cne (Get-Sha256HexLower -Path $LiteralContractBaselinePath)) {
        throw "GUI resume requires the unchanged original literal-contract baseline snapshot."
    }
}
else { Copy-Item -LiteralPath $LiteralContractBaselinePath -Destination $literalBaselineSnapshotPath -Force }
$codeSigningContext = Get-CodeSigningContext
if ($ResumeGuiCompile) {
    if ($EnableInProcessRuntimeIntegrityGuard -or $EnableCecilStringEncryption) {
        throw "GUI resume does not support configurations that generate runtime guard or string sources."
    }
    $guiCompileRequest = Open-GuiUnityCompileRequest -ProjectRoot $CompileProjectRoot `
        -SourcePackageRoot $SourcePackageRoot -PackageId $PackageId -Version $Version `
        -AssemblyName $AssemblyName -ReceiptPath $ResumeGuiCompileReceiptPath
    Ensure-MonoCecilLoaded
    $guiCompileReceipt = Wait-GuiUnityCompileReceipt -Request $guiCompileRequest -TimeoutSeconds $UnityGuiCompileTimeoutSeconds
    $resumeReports = Get-GuiUnityCompileResumePayloadReports -Request $guiCompileRequest `
        -TextureReportPath (Join-Path $PrivateBackupRoot "texture-array-payload-$Version.json")
    $normalizerFiles = [Collections.Generic.List[object]]::new()
    $normalizerNames = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $requiredNormalizerNames = @($ExpressionMenuNormalizerRequiredFileNames + $ExpressionMenuNormalizerManifestFileName)
    foreach ($file in $resumeReports.NormalizerFiles) {
        if (($file.Name -cnotin @($requiredNormalizerNames + $ExpressionMenuNormalizerOptionalFileNames)) -or
            -not $normalizerNames.Add($file.Name)) { throw "GUI resume normalizer file contract is invalid." }
        $current = Get-ExpressionMenuNormalizerFileReport -RootPath $ExpressionMenuNormalizerStageRoot -FileName $file.Name
        if ($current.SHA256 -cne $file.SHA256 -or $current.Length -ne $file.Length) {
            throw "GUI resume normalizer payload changed after receipt validation."
        }
        [void]$normalizerFiles.Add($current)
    }
    foreach ($name in $requiredNormalizerNames) {
        if (-not $normalizerNames.Contains($name)) { throw "GUI resume normalizer file contract is incomplete." }
    }
    $expressionMenuNormalizerReport = [PSCustomObject]@{
        ProjectPath = ConvertTo-FullPath $ExpressionMenuNormalizerProjectPath
        TargetFramework = $ExpressionMenuNormalizerTargetFramework; Configuration = $ExpressionMenuNormalizerConfiguration
        StageRoot = ConvertTo-FullPath $ExpressionMenuNormalizerStageRoot
        RequiredFileNames = @($ExpressionMenuNormalizerRequiredFileNames)
        OptionalFileNamesIncluded = @($ExpressionMenuNormalizerOptionalFileNames | Where-Object { $normalizerNames.Contains($_) })
        SignedFileNames = @($ExpressionMenuNormalizerSignedFileNames); Files = @($normalizerFiles.ToArray())
        ResumeReconstructed = $true; BuildReexecuted = $false
    }
    $textureArrayPayloadReport = $resumeReports.TextureReport
    if ($RequireTextureArrayPayload -and -not $textureArrayPayloadReport.Enabled) {
        throw "GUI resume request does not contain the required texture payload."
    }
    Test-ExpressionMenuNormalizerPackageDirectory -RootPath $ExpressionMenuNormalizerStageRoot `
        -ExpectedReport $expressionMenuNormalizerReport -Context $codeSigningContext
    if ($textureArrayPayloadReport.Enabled) {
        if (-not $codeSigningContext.Required) { throw "GUI resume texture payload requires signed artifacts." }
        Import-Module $TextureArrayPayloadModulePath -Force
        Test-TextureArrayPayloadDirectory -Root (Join-Path $SourcePackageRoot 'Tools~\TextureArrayLayoutTool') `
            -ExpectedReport $textureArrayPayloadReport `
            -VerifySignature { param($Path, $Context) Test-CodeSignature -Path $Path -Context $Context } -Context $codeSigningContext
    }
    $guardSourcePath = Join-Path $SourcePackageRoot 'Editor\Utils\AvatarRecoveryIntegrityGuard.cs'
    $decryptorSourcePath = Join-Path $SourcePackageRoot 'Editor\Utils\AvatarRecoveryStringDecryptor.cs'
    if ((Test-Path -LiteralPath $guardSourcePath) -or (Test-Path -LiteralPath $decryptorSourcePath)) {
        throw "GUI resume found retired generated source files; no source changes will be made."
    }
    $runtimeIntegritySourceReport = [PSCustomObject]@{ Enabled = $false; SourcePath = $guardSourcePath
        RemovedLegacySource = $null; Reason = 'ExternalSidecarOnly'; ResumeReconstructed = $true }
    $stringDecryptorSourceReport = [PSCustomObject]@{ Enabled = $false; SourcePath = $decryptorSourcePath
        KeyLength = 0; Reason = 'RetiredIneffectiveLocalEncryption'; ResumeReconstructed = $true }
}
else {
    $expressionMenuNormalizerReport = Invoke-ExpressionMenuNormalizerBuildAndStage -Context $codeSigningContext
    $textureArrayPayloadReport = Invoke-TextureArrayPayloadBuildAndStage -Context $codeSigningContext
    $runtimeIntegritySourceReport = Ensure-RuntimeIntegrityGuardSource -Context $codeSigningContext
    $stringDecryptorSourceReport = Ensure-StringDecryptorSource
}

$scan = Get-SourceScan -SourceRoot (Join-Path $SourcePackageRoot "Editor")
$scanPath = Join-Path $PrivateBackupRoot "static-scan-$Version.json"
$scan | ConvertTo-Json -Depth 80 | Set-Content -LiteralPath $scanPath -Encoding UTF8
Copy-Item -LiteralPath $scanPath -Destination $LocalPrivateBackupRoot -Force
Assert-SourceScanAllowlist -Scan $scan -AllowlistPath $ReflectionSerializationAllowlistPath

if (-not $ResumeGuiCompile) {
    Initialize-CompileProject
    $compileIntegritySourcePath = Join-Path $CompileProjectRoot "Packages\$PackageId\Editor\Core\ExpressionMenuNormalizerPayloadIntegrity.cs"
    Write-ExpressionMenuNormalizerIntegritySource -ExpectedReport $expressionMenuNormalizerReport -TargetPath $compileIntegritySourcePath
}
if ($UnityCompileMode -eq "GuiReceipt") {
    if (-not $ResumeGuiCompile) {
        $guiCompileRequest = New-GuiUnityCompileRequest `
        -ProjectRoot $CompileProjectRoot `
        -SourcePackageRoot $SourcePackageRoot `
        -PackageId $PackageId `
        -Version $Version `
        -AssemblyName $AssemblyName `
        -ExporterRoot (Join-Path $RepoRoot "Build\GuiUnityCompile") `
        -NormalizerReport $expressionMenuNormalizerReport `
        -TextureReport $textureArrayPayloadReport
        Ensure-MonoCecilLoaded
        $guiCompileReceipt = Wait-GuiUnityCompileReceipt -Request $guiCompileRequest -TimeoutSeconds $UnityGuiCompileTimeoutSeconds
    }
    foreach ($evidencePath in @($guiCompileRequest.RequestPath, $guiCompileReceipt.ReceiptPath)) {
        Copy-Item -LiteralPath $evidencePath -Destination $PrivateBackupRoot -Force
        Copy-Item -LiteralPath $evidencePath -Destination $LocalPrivateBackupRoot -Force
    }
}
elseif (-not $SkipUnityCompile) {
    $compileLog = Invoke-UnityCompile -UnityProjectRoot $CompileProjectRoot
    Copy-Item -LiteralPath $compileLog -Destination $PrivateBackupRoot -Force
    Copy-Item -LiteralPath $compileLog -Destination $LocalPrivateBackupRoot -Force
}

$compiledDll = Join-Path $CompileProjectRoot "Library\ScriptAssemblies\$AssemblyFileName"
if (-not (Test-Path $compiledDll)) {
    throw "Compiled DLL was not found: $compiledDll"
}
Test-CompiledExpressionMenuNormalizerIntegrity `
    -DllPath $compiledDll `
    -ExpectedReport $expressionMenuNormalizerReport

$inputDir = Join-Path $ProtectionRoot "input"
$outputDir = Join-Path $ProtectionRoot "obfuscated"
Remove-SafeDirectory $inputDir
Remove-SafeDirectory $outputDir
Ensure-Directory $inputDir
Ensure-Directory $outputDir

$protectedInputDll = Join-Path $inputDir $AssemblyFileName
Copy-Item -LiteralPath $compiledDll -Destination $protectedInputDll -Force
if ($UnityCompileMode -eq "GuiReceipt" -and
    (Get-Sha256HexLower -Path $protectedInputDll) -cne $guiCompileReceipt.AssemblySha256) {
    throw "GUI-compiled DLL changed before the protection input was copied."
}
Test-AvatarRecoveryLogIsolation `
    -Path $protectedInputDll `
    -ExpectedFacadeTypeName "EditorTools.AvatarRecovery.Debug" | Out-Null

$buildMetadataSanitizationReport = Remove-NonRuntimeBuildMetadata -Path $protectedInputDll
Write-Host "Build-only metadata removed: types=$($buildMetadataSanitizationReport.RemovedTypeCount) privateDataFields=$($buildMetadataSanitizationReport.RemovedPrivateDataFieldCount)"
$stringHidingProbeReport = Disable-StringHidingProbe -Path $protectedInputDll
Write-Host "String hiding probe neutralized: $($stringHidingProbeReport.NeutralizedMethodCount)"
$patchedCount = Clear-SourceDocumentPaths -Path $protectedInputDll
Write-Host "Source document paths sanitized before Obfuscar: $patchedCount"
$patchedDebugSymbols = Clear-DebugSymbolPaths -Path $protectedInputDll
Write-Host "Debug symbol paths sanitized before Obfuscar: $patchedDebugSymbols"
$repairToolProject = Join-Path $RepoRoot "Build\RepairCoreLibReference\RepairCoreLibReference.csproj"
$repairOutput = & dotnet run --project $repairToolProject -- (ConvertTo-FullPath $protectedInputDll) 2>&1
if ($LASTEXITCODE -ne 0) { throw "RepairCoreLibReference failed: $repairOutput" }
Write-Host "System.Private.CoreLib repair (pre-Obfuscar): $repairOutput"
Test-BinaryLeak -Path $protectedInputDll

$assemblySearchPaths = Get-AssemblySearchPaths -UnityProjectRoot $CompileProjectRoot
$publicApiReport = Test-PublicApiAllowlist `
    -DllPath $protectedInputDll `
    -AllowlistPath $PublicApiAllowlistPath `
    -AssemblySearchPaths $assemblySearchPaths
$runtimeIntegrityInjectionReport = Inject-RuntimeIntegrityGuardCalls `
    -Path $protectedInputDll `
    -TargetListPath $RuntimeIntegrityGuardTargetsPath
$runtimeIntegrityInjectionPath = Join-Path $PrivateBackupRoot "runtime-integrity-injection-$Version.json"
$runtimeIntegrityInjectionReport | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $runtimeIntegrityInjectionPath -Encoding UTF8
Copy-Item -LiteralPath $runtimeIntegrityInjectionPath -Destination $LocalPrivateBackupRoot -Force

$antiDebugReport = Inject-AntiDebugChecks `
    -Path $protectedInputDll `
    -TargetListPath $AntiDebugTargetsPath
$antiDebugReportPath = Join-Path $PrivateBackupRoot "anti-debug-$Version.json"
$antiDebugReport | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $antiDebugReportPath -Encoding UTF8
Copy-Item -LiteralPath $antiDebugReportPath -Destination $LocalPrivateBackupRoot -Force

$controlFlowObfuscationReport = Invoke-CecilControlFlowObfuscation `
    -Path $protectedInputDll `
    -TargetListPath $ControlFlowObfuscationAllowlistPath
$controlFlowReportPath = Join-Path $PrivateBackupRoot "cecil-control-flow-$Version.json"
$controlFlowObfuscationReport | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $controlFlowReportPath -Encoding UTF8
Copy-Item -LiteralPath $controlFlowReportPath -Destination $LocalPrivateBackupRoot -Force

$antiDecompileReport = Invoke-CecilAntiDecompile `
    -Path $protectedInputDll `
    -TargetListPath $AntiDecompileAllowlistPath
$antiDecompileReportPath = Join-Path $PrivateBackupRoot "anti-decompile-$Version.json"
$antiDecompileReport | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $antiDecompileReportPath -Encoding UTF8
Copy-Item -LiteralPath $antiDecompileReportPath -Destination $LocalPrivateBackupRoot -Force
$repairOutput2 = & dotnet run --project $repairToolProject -- (ConvertTo-FullPath $protectedInputDll) 2>&1
if ($LASTEXITCODE -ne 0) { throw "RepairCoreLibReference failed (post-Cecil): $repairOutput2" }
Write-Host "System.Private.CoreLib repair (post-Cecil): $repairOutput2"
Test-BinaryLeak -Path $protectedInputDll

$configPath = Join-Path $PrivateBackupRoot "obfuscar-$Version.xml"
New-ObfuscarConfig -InputDll $protectedInputDll -OutputDir $outputDir -Scan $scan -AssemblySearchPaths $assemblySearchPaths -ConfigPath $configPath
Copy-Item -LiteralPath $configPath -Destination $LocalPrivateBackupRoot -Force

& $ObfuscarExe $configPath
if ($LASTEXITCODE -ne 0) {
    throw "Obfuscar failed."
}

$obfuscatedDll = Join-Path $outputDir $AssemblyFileName
if (-not (Test-Path $obfuscatedDll)) {
    throw "Obfuscated DLL was not found: $obfuscatedDll"
}

$stringEncryptionReport = Invoke-CecilStringEncryption `
    -Path $obfuscatedDll `
    -TargetListPath $StringEncryptionAllowlistPath `
    -SourceReport $stringDecryptorSourceReport `
    -MappingPath (Join-Path $outputDir "Mapping.txt")
if ($EnableCecilStringEncryption -and -not $DisableCecilStringEncryption -and [int]$stringEncryptionReport.EncryptedStringCount -le 0) {
    throw "Cecil string encryption did not encrypt any string literals."
}
$stringEncryptionReportPath = Join-Path $PrivateBackupRoot "cecil-string-encryption-$Version.json"
$stringEncryptionReport | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $stringEncryptionReportPath -Encoding UTF8
Copy-Item -LiteralPath $stringEncryptionReportPath -Destination $LocalPrivateBackupRoot -Force

$hideStringsImpactReport = Get-HideStringsImpactReport `
    -Path $obfuscatedDll `
    -StringEncryptionReport $stringEncryptionReport
$hideStringsImpactReportPath = Join-Path $PrivateBackupRoot "hide-strings-impact-$Version.json"
$hideStringsImpactReport | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $hideStringsImpactReportPath -Encoding UTF8
Copy-Item -LiteralPath $hideStringsImpactReportPath -Destination $LocalPrivateBackupRoot -Force

$repairOutputPostObfuscar = & dotnet run --project $repairToolProject -- (ConvertTo-FullPath $obfuscatedDll) 2>&1
if ($LASTEXITCODE -ne 0) { throw "RepairCoreLibReference failed (post-Obfuscar): $repairOutputPostObfuscar" }
Write-Host "System.Private.CoreLib repair (post-Obfuscar): $repairOutputPostObfuscar"
$branchSanitizationReport = Invoke-CecilBranchSanitization -Path $obfuscatedDll
Write-Host "Post-pipeline branch sanitization: expanded=$($branchSanitizationReport.ExpandedShortBranchCount) methods=$($branchSanitizationReport.SanitizedMethodCount)"
Test-AvatarRecoveryLogIsolation -Path $obfuscatedDll | Out-Null
Test-ForbiddenAssemblyReferences -Path $obfuscatedDll
Test-UnityEditorWindowFieldNameCollisions -Path $obfuscatedDll -Scan $scan
Test-UnitySerializedFieldNameCollisions -Path $obfuscatedDll
$patchedAfterObfuscar = Clear-SourceDocumentPaths -Path $obfuscatedDll
Write-Host "Source document paths sanitized after Obfuscar: $patchedAfterObfuscar"
$patchedDebugSymbolsAfterObfuscar = Clear-DebugSymbolPaths -Path $obfuscatedDll
Write-Host "Debug symbol paths sanitized after Obfuscar: $patchedDebugSymbolsAfterObfuscar"
$publicApiReport = Test-PublicApiAllowlist `
    -DllPath $obfuscatedDll `
    -AllowlistPath $PublicApiAllowlistPath `
    -AssemblySearchPaths $assemblySearchPaths
Test-BinaryLeak -Path $obfuscatedDll
Test-StringHidingProbeAbsent -Path $obfuscatedDll
Invoke-CodeSign -Path $obfuscatedDll -Context $codeSigningContext
Test-CodeSignature -Path $obfuscatedDll -Context $codeSigningContext
Save-CodeSignatureReport -Path $obfuscatedDll -ReportName "signature-obfuscated-$Version.json" -Context $codeSigningContext
$runtimeIntegritySidecarPath = Join-Path $outputDir $RuntimeIntegritySidecarFileName
$runtimeIntegritySidecarReport = Write-RuntimeIntegritySidecar `
    -DllPath $obfuscatedDll `
    -SidecarPath $runtimeIntegritySidecarPath `
    -Context $codeSigningContext
Test-BinaryLeak -Path $obfuscatedDll
Test-StringHidingProbeAbsent -Path $obfuscatedDll

Get-ChildItem -LiteralPath $outputDir -Force |
    Where-Object { $_.Name -match 'Mapping|rename|report|obfuscar' } |
    ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $PrivateBackupRoot -Force
        Copy-Item -LiteralPath $_.FullName -Destination $LocalPrivateBackupRoot -Force
    }

Initialize-ProjectPackage
$packagedAssetRipperZip = Join-Path `
    $ProjectPackageRoot `
    "Tools~\AssetRipper\AssetRipper.zip"
if (-not (Test-Path -LiteralPath $packagedAssetRipperZip -PathType Leaf)) {
    throw "Bundled AssetRipper ZIP was not copied into the project package."
}
$packagedAssetRipperZipSha256 = Get-Sha256HexLower `
    -Path $packagedAssetRipperZip
if ($packagedAssetRipperZipSha256 -cne $ExpectedAssetRipperZipSha256) {
    throw (
        "Packaged AssetRipper ZIP hash mismatch: " +
        $packagedAssetRipperZipSha256)
}
$packagedExpressionMenuNormalizerRoot = Join-Path `
    $ProjectPackageRoot `
    "Tools~\ExpressionMenuNormalizer"
Test-ExpressionMenuNormalizerPackageDirectory `
    -RootPath $packagedExpressionMenuNormalizerRoot `
    -ExpectedReport $expressionMenuNormalizerReport `
    -Context $codeSigningContext
if ($textureArrayPayloadReport.Enabled) {
    Test-TextureArrayPayloadDirectory `
        -Root (Join-Path $ProjectPackageRoot "Tools~\TextureArrayLayoutTool") `
        -ExpectedReport $textureArrayPayloadReport `
        -VerifySignature { param($Path, $Context) Test-CodeSignature -Path $Path -Context $Context } `
        -Context $codeSigningContext
}
$packagedDll = Join-Path $ProjectPackageRoot "Editor\$AssemblyFileName"
Copy-Item -LiteralPath $obfuscatedDll -Destination $packagedDll -Force
$packagedRuntimeIntegritySidecar = Join-Path $ProjectPackageRoot "Editor\$RuntimeIntegritySidecarFileName"
if ($runtimeIntegritySidecarReport.Created) {
    Copy-Item -LiteralPath $runtimeIntegritySidecarPath -Destination $packagedRuntimeIntegritySidecar -Force
    Test-RuntimeIntegritySidecarFile `
        -DllPath $packagedDll `
        -SidecarPath $packagedRuntimeIntegritySidecar `
        -ExpectedThumbprint $codeSigningContext.ExpectedThumbprint
}
elseif (Test-Path -LiteralPath $packagedRuntimeIntegritySidecar) {
    Remove-Item -LiteralPath $packagedRuntimeIntegritySidecar -Force
}
Test-CodeSignature -Path $packagedDll -Context $codeSigningContext
Test-ForbiddenAssemblyReferences -Path $packagedDll
Test-UnityEditorWindowFieldNameCollisions -Path $packagedDll -Scan $scan
Test-UnitySerializedFieldNameCollisions -Path $packagedDll
Test-AvatarRecoveryLogIsolation -Path $packagedDll | Out-Null

# 復元時の挙動を変えず、署名済み候補の公開値だけを旧配布物と比較します。
$literalContractReportPath = Join-Path $PrivateBackupRoot "literal-contract-$Version.json"
$literalContractReport = Test-AvatarRecoveryLiteralContract `
    -BaselinePath $literalBaselineSnapshotPath `
    -CandidatePath $packagedDll `
    -CandidateVersion $Version `
    -PolicyPath $StringLiteralPolicyPath `
    -OutputPath $literalContractReportPath
Copy-Item -LiteralPath $literalContractReportPath -Destination $LocalPrivateBackupRoot -Force
if (-not $literalContractReport.Passed) {
    throw "設定キー・SDK照合名に差分があるか、候補DLLに秘密候補が含まれています。非公開のliteral-contract報告を確認してください。"
}
$literalAddedCount = @($literalContractReport.Comparisons.SettingsKeys.Added).Count + @($literalContractReport.Comparisons.SdkNames.Added).Count
$literalRemovedCount = @($literalContractReport.Comparisons.SettingsKeys.Removed).Count + @($literalContractReport.Comparisons.SdkNames.Removed).Count
$literalApprovedSdkAddedCount = @($literalContractReport.Comparisons.SdkNames.ApprovedAdded).Count
Write-Host "Literal contract verified: settings=$($literalContractReport.Comparisons.SettingsKeys.CandidateCount), SDK names=$($literalContractReport.Comparisons.SdkNames.CandidateCount), added=$literalAddedCount, removed=$literalRemovedCount, approvedSdkAdditions=$literalApprovedSdkAddedCount."

& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $RepoRoot "BuildVpmRepository.ps1") `
    -ProjectRoot $ProjectRoot `
    -BaseUrl $BaseUrl `
    -MaximumPublishedVersion $Version `
    -MaximumPublishedVersionCount $PublishedVersionLimit
if ($LASTEXITCODE -ne 0) {
    throw "VPM repository build failed."
}

$publishedIndex = Get-Content -LiteralPath (Join-Path $RepoRoot "index.json") -Raw | ConvertFrom-Json
$publishedVersions = @(
    $publishedIndex.packages.$PackageId.versions.PSObject.Properties.Name
)
if ($publishedVersions.Count -ne $PublishedVersionLimit -or
    $publishedVersions[0] -ne $Version) {
    throw (
        "VPM repository version scope mismatch. Expected $Version first and exactly " +
        "$PublishedVersionLimit published versions, found: " +
        ($publishedVersions -join ", "))
}
$sortedPublishedVersions = @(
    $publishedVersions |
        Sort-Object { [version]$_ } -Descending
)
if (($publishedVersions -join "|") -cne ($sortedPublishedVersions -join "|")) {
    throw (
        "VPM repository versions are not in descending order: " +
        ($publishedVersions -join ", "))
}

$zipPath = Join-Path $RepoRoot "packages\$PackageId-$Version.zip"
Test-PackageZip `
    -ZipPath $zipPath `
    -ExpressionMenuNormalizerReport $expressionMenuNormalizerReport
if ($textureArrayPayloadReport.Enabled) {
    Test-TextureArrayPayloadZip -ZipPath $zipPath -ExpectedReport $textureArrayPayloadReport
}
Test-CodeSignature -Path $packagedDll -Context $codeSigningContext
Save-CodeSignatureReport -Path $packagedDll -ReportName "signature-packaged-$Version.json" -Context $codeSigningContext
Test-BinaryLeak -Path $packagedDll
Test-StringHidingProbeAbsent -Path $packagedDll
Write-PublicChecksumManifest `
    -ZipPath $zipPath `
    -DllPath $packagedDll `
    -RuntimeIntegritySidecarPath $packagedRuntimeIntegritySidecar `
    -Context $codeSigningContext
Write-PublicDetachedSignatures `
    -ZipPath $zipPath `
    -ChecksumPath (Join-Path $RepoRoot "checksums\$PackageId-$Version.sha256.txt") `
    -IndexPath (Join-Path $RepoRoot "index.json") `
    -Context $codeSigningContext
Test-PublicReleaseSecrets
Write-ProtectionBuildReport `
    -Scan $scan `
    -PublicApiReport $publicApiReport `
    -BuildMetadataSanitizationReport $buildMetadataSanitizationReport `
    -StringHidingProbeReport $stringHidingProbeReport `
    -RuntimeIntegritySourceReport $runtimeIntegritySourceReport `
    -RuntimeIntegrityInjectionReport $runtimeIntegrityInjectionReport `
    -AntiDebugReport $antiDebugReport `
    -StringEncryptionReport $stringEncryptionReport `
    -HideStringsImpactReport $hideStringsImpactReport `
    -LiteralContractReport $literalContractReport `
    -AntiDecompileReport $antiDecompileReport `
    -BranchSanitizationReport $branchSanitizationReport `
    -RuntimeIntegritySidecarReport $runtimeIntegritySidecarReport `
    -ControlFlowObfuscationReport $controlFlowObfuscationReport `
    -ExpressionMenuNormalizerReport $expressionMenuNormalizerReport `
    -TextureArrayPayloadReport $textureArrayPayloadReport `
    -InputDll $protectedInputDll `
    -ObfuscatedDll $obfuscatedDll `
    -SignedDll $packagedDll `
    -ZipPath $zipPath `
    -ChecksumPath (Join-Path $RepoRoot "checksums\$PackageId-$Version.sha256.txt") `
    -ObfuscarConfigPath $configPath `
    -CodeSigningContext $codeSigningContext

Write-Host "Protected package created: $zipPath"
Write-Host "Private backup root: $PrivateBackupRoot"
Write-Host "Local private backup root: $LocalPrivateBackupRoot"
