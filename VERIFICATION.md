# Verify an AvatarRecovery download

Download the ZIP and its matching SHA-256 checksum file from the [AvatarRecovery GitHub Releases](https://github.com/Nickel-JP/avatar-recovery-unity/releases). Obtain the expected checksum and signer certificate through a trusted source.

Save the ZIP and the [published code-signing certificate](certificates/avatar-recovery-self-signed-code-signing.cer) in the same folder. Open PowerShell in that folder and set the version to match the ZIP you downloaded.

## Check the ZIP checksum

```powershell
$version = '2.0.11'
$zip = "com.nickel-jp.avatar-recovery-$version.zip"
Get-FileHash -LiteralPath $zip -Algorithm SHA256
```

Compare the hash with the ZIP entry in the checksum file. Use the package only if the hashes match.

## Verify the built-in World Events module

Starting with 2.0.11, World Events is part of the signed ZIP. No separate TGZ is required. Use a trusted checkout of the matching tag and the published certificate to check the module within your download.

    ./Build/Verify-IntegratedWorldEvents.ps1 -ZipPath $zip -CertificatePath './avatar-recovery-self-signed-code-signing.cer'

### Verify the separate module for 2.0.10 only

Use the matching release files in a single folder. Download the World Events TGZ and its .sig file, the main .sha256.txt and its .sig file, and the published .cer certificate. Obtain [Verify-WorldEvents.ps1](Build/Verify-WorldEvents.ps1) from a trusted checkout of this release. In PowerShell 7.2 or later, run the following command from that checkout with the download folder as the last argument.

    ./Build/Verify-WorldEvents.ps1 -Version 2.0.10 -Flat -Directory 'C:\Downloads\AvatarRecovery'

The verifier checks the certificate, the signatures on both the TGZ and the checksum file, and the TGZ entry in the signed checksum list. Stop if any check fails. The main ZIP signature alone covers only the ZIP.

## Check the DLL signature

Run these commands in the same PowerShell session. Use a new folder name if the extraction folder already exists.

```powershell
$out = '.\avatar-recovery-verify'
Expand-Archive -LiteralPath $zip -DestinationPath $out
$dllName = 'Editor\EditorTools.AvatarRecovery.Editor.dll'
$dll = Join-Path $out $dllName
$certPath = Resolve-Path 'avatar-recovery-self-signed-code-signing.cer'
$cert = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($certPath.Path)
$signature = Get-AuthenticodeSignature -FilePath $dll
$signature | Select-Object Status, StatusMessage
$signature.SignerCertificate.Thumbprint
$cert.Thumbprint
```

The two thumbprints must match. A self-signed certificate may show as untrusted on Windows. A missing signature, a hash mismatch, or a different signer means the check failed.

Verify the signed tag matching the download (for example, `v2.0.11`) against the release merge commit.

## Release tag verification keys

Published versions 2.0.4 through 2.0.11 use the [current release-tag public key](certificates/avatar-recovery-release-tag-signing-key.pub), with fingerprint `SHA256:oCJIZOFq17VJDreS1VEy7Bjd7yV9L07rWaQGKWLmkSI`. The [allowed signers](certificates/avatar-recovery-release-tag-allowed-signers) also retain the [previous public key](certificates/avatar-recovery-release-tag-signing-key-legacy.pub) for historical tags.

This tag-key update does not change the VPM repository URL, package ID, package code-signing certificate, or update-notification signing identities. Existing VCC and ALCOM repository registrations remain valid.

## Maintainer Commands

Run the rebuild command from the repository root. The settings below are for maintainers who sign release-related commits.

### Rebuild

```powershell
powershell -ExecutionPolicy Bypass -File .\BuildVpmRepository.ps1 `
  -ProjectRoot "<path-to-UnityProject>" `
  -BaseUrl "https://nickel-jp.github.io/avatar-recovery-unity"
```

### Enable signed commits

```powershell
git config --global commit.gpgsign true
# For SSH signing:
git config --global gpg.format ssh
git config --global user.signingkey "<path-to-your-public-ssh-key>"
```
