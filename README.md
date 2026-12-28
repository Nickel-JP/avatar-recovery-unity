# AvatarRecovery Unity

Restore supported Unity AssetBundles in Avatar and World projects on Windows. [Export selected objects to FBX for Blender](#fbx-export-for-blender).

**[Stable release 2.0.13](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.13)** · [Update history](#update-history)

## Install

Choose your package manager to add the repository.

[![Add to VCC](https://img.shields.io/badge/VCC-Add%20Repository-2563eb?style=for-the-badge&logo=unity&logoColor=white)](https://nickel-jp.github.io/avatar-recovery-unity/add/)

[![When adding a package in ALCOM](assets/badges/when-adding-package-in-alcom.svg)](https://nickel-jp.github.io/avatar-recovery-unity/add/alcom/)

Open your Avatar or World project in VCC or ALCOM and install **Avatar Recovery**.

Close Unity, refresh the repository in VCC or ALCOM and select **2.0.13**.

VCC and ALCOM list the three newest supported versions. The withdrawn 1.3.x ZIPs are excluded from the current package directory. Their changelog entries and historical Git copies are retained.

[ALCOM](https://booth.pm/ja/items/6448396) is a cross-platform open-source alternative to VRChat Creator Companion, built on [vrc-get](https://github.com/vrc-get/vrc-get).

### World Events is now included

Starting with 2.0.11, install or update Avatar Recovery only. Unity loads the built-in Editor module for compatible World projects. It helps the Worlds SDK read TextMeshPro input selection events, including outside recovery. Avatar projects do not need the Worlds SDK.

Open **Settings → World Events** to see the detected SDK versions and status. **Automatic** requires matching stable Base and Worlds releases from 3.10.6 up to, but excluding, 3.11.0, with Udon, the UDON scripting define and TextMeshPro available. Choose **Disabled** to turn off the built-in module for this project. Unity reloads scripts after you change this setting.

**Upgrading from the separate 2.0.10 module**

If you installed the old module, it takes priority. Remove only **AvatarRecovery World Events** in **Window → Package Manager**, then choose **Automatic**. Remove the old module before uninstalling the Worlds SDK. See **AvatarRecovery → Manual → 2.1** in English or Japanese for the steps.

Older ZIPs and signatures remain available from GitHub Releases for [2.0.0](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.0), [2.0.6](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.6), [2.0.7](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.7) and [2.0.8](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.8). Use these links for archived versions.

### Unity Input System warning

Unity is asking whether to enable the new Input System. If you're only recovering assets with AvatarRecovery, select **No** to keep your current input settings.


![Unity Input System warning dialog with Yes and No buttons](assets/install/unity-input-system-warning.png)

## VPM Repository

For a manual setup, copy the [VPM repository URL](https://nickel-jp.github.io/avatar-recovery-unity/index.json).
For vrc-get, use `vrc-get repo add` followed by that URL.

## AvatarRecover Demonstration Movie

[Watch the AvatarRecover demo](https://nickel-jp.github.io/avatar-recovery-unity/demo/)

[![AvatarRecover demo preview](assets/demo/avatarrecover-demonstration.jpg)](https://nickel-jp.github.io/avatar-recovery-unity/demo/)

Music: [youth — Toby Schay](https://www.youtube.com/watch?v=1fjAWslBuRA).

## AvatarRecovery Community Server

Join the official AvatarRecovery Discord server for update announcements, bug reports, troubleshooting, and discussion with other users.

[Join the AvatarRecovery Community Server](https://discord.gg/M9nFq8HXv)

日本語: [AvatarRecovery Community Serverに参加する方はこちらから](https://discord.gg/M9nFq8HXv)

## Public Verification

Before importing a manually downloaded package, compare its SHA-256 with the checksum for that version. You can also check the DLL signature against the published certificate.

- [Download verification steps](VERIFICATION.md)
- [2.0.13 SHA-256 checksum](checksums/com.nickel-jp.avatar-recovery-2.0.13.sha256.txt)
- [2.0.12 SHA-256 checksum](checksums/com.nickel-jp.avatar-recovery-2.0.12.sha256.txt)
- [Code-signing certificate](certificates/avatar-recovery-self-signed-code-signing.cer)

## Standard and Supplemental Recovery

Start standard recovery from **File Recovery**. After it finishes, review the summary. When the dialog offers **追加復元を開始**, select it to try to recover the remaining assets or choose **OK** to close the dialog.

To continue later, use the **Additional Recovery** section near the top of File Recovery. Select the restored data and click **Additional Recovery...**. The same button is available inside **Recovery History**. Keep the original file, restored output, and continuation data.

In **Settings > Supplemental restoration**, choose **Manual** or **Automatic**. Manual is the default. Automatic starts supplemental recovery only if there are eligible assets and the required recovery data is available. You can start detailed validation from Recovery History. Supplemental work can take several minutes to 30 minutes or more, depending on the bundle and system.

After the additional pass, review `復元内容.txt` and the files in `txt` for missing items, preserved edits and limits on verification.

## FBX Export for Blender

Open **AvatarRecovery → FBX Export**. Drag a GameObject from the Hierarchy or a prefab from the Project window into the drop area. Check a parent to include its descendants, or choose individual parts. Check the mesh count before exporting. The exporter works without an additional Unity package.

Use **Settings → FBX Export** to set the output folder. In **FBX Export → Advanced settings**, choose whether to ask for a file name each time. The same panel controls the origin, LOD, inactive objects, renderer filters, static mesh sharing, tangents, skinning, blend shapes and materials.

Textures are embedded by default. For external textures, keep the FBX and its adjacent `_Textures` folder together. To export without images, choose the no-textures option. In Blender, use Material Preview to see the assigned images. Unity shaders, scripts and animations are not included.

Keep skinning and blend shapes for editing. To capture the current pose and expression as a static mesh, bake the pose. This removes skin weights and shape keys from the exported mesh and leaves the Unity object unchanged.

## Reproducible Tests

The Unity tests check shader and material settings using generated assets. No private avatar files are required.

[Test instructions and results](Tests/README.md)

## Security Model and Limits

Published verification information supports distribution-integrity checks. Obtain expected values through an independently trusted channel; information downloaded only from the same compromised origin cannot establish trust by itself.

Code distributed to a client cannot guarantee confidentiality or immutability. Keep truly sensitive processing on a controlled server.

## Technical Specifications

- **Unity** — Unity 2022.3.22f1
- **VRChat SDK** — `com.vrchat.base`, 3.10.5 to below 3.11.0
- **Package ID** — `com.nickel-jp.avatar-recovery`
- **Target OS** — Windows 10 / 11
- **External extractor** — bundled AssetRipper 1.3.14
- **License** — [AvatarRecovery Custom License](LICENSE)

Avatar projects should install `VRChat SDK - Avatars`; world projects should install `VRChat SDK - Worlds`. Keep VRChat SDK packages on the same version line.

## Update History

### Version 2.0.13 - FBX export for Blender and clearer recovery results

- Export selected objects or individual parts to a binary FBX directly from AvatarRecovery. Choose a destination in Settings and adjust export options in FBX Export. No additional Unity package is required.
- Keep bones, weights and blend shapes for editing, or bake the current pose. Embed textures, save them beside the FBX, or omit them. Choose which LOD and hidden meshes to include.
- Check the completion dialog or Recovery History for saved assets and any steps that remain. Open `復元内容.txt` in the output folder for a summary and the `txt` subfolder for details.
- Additional recovery is offered automatically only when a supported asset needs it and the required files are available. Manual recovery remains available from Recovery History.
- Unity built-in materials no longer appear as missing files. Exporting a Unity package preserves existing files with the same name. Missing package files are identified after an incomplete update.
- The supported SDK range is unchanged. Restored assets can still require original scripts and shaders. Check dependencies before use.
- We tested a fresh installation and an upgrade from 2.0.12 in ALCOM with VRChat SDK 3.10.6. All 66 files matched the signed package in both cases. The other nine packages kept their versions and dependencies.
- All 64 public EditMode tests passed on Unity 2022.3.22f1, along with 30 package self-tests and 24 repository tests. We exported one selected child from a two-mesh model and verified that only that mesh opened for editing in Blender 4.2.1. We did not test playback or rendering in VRChat.

[2.0.13 validation scope](Tests/Results/2.0.13-Validation/summary.json) · [View the full update history](UPDATE_HISTORY.md)

## License

AvatarRecovery v1.1.0 and later are distributed under the AvatarRecovery Custom License. See `LICENSE`.

Earlier AvatarRecovery releases published under the MIT License remain governed by their original license terms.

AssetRipper and SARS are separate projects governed by their own licenses. For AssetRipper, AvatarRecovery bundles only AssetRipper.exe and the related files required for it to run. AssetRipper and SARS source code are not included.

## Ethical Use

Use this tool only for files you have the right to inspect or recover, such as assets you created or legitimately purchased, assets you own as backups, or assets you are explicitly authorized to maintain.

Do not use this tool to steal, clone, extract, modify, redistribute, resell, re-upload, or impersonate another creator's work.

## Rebuild

[Maintainer rebuild command](VERIFICATION.md#rebuild).

Rebuilding updates `index.json` and package metadata locally. Commit, push, and GitHub Pages publication are separate maintainer actions.

## Maintainer Security

Protected releases are built locally. GitHub Actions intentionally stays lightweight: `.github/workflows/verify-build.yml` performs PowerShell syntax checks, runs the protection self tests against the checked-in public package, and audits the GitHub Pages artifacts through `Invoke-PublishedReleaseAudit.ps1`. Full protected-build reproduction is not run in CI because it would require Unity licensing, VRChat SDK setup, private source workspace state, and signing material.

The release process validates distribution artifacts and rejects unintended sensitive data before publication. Implementation details are maintained in private audit records.

Maintainers should use GitHub Vigilant Mode and signed commits for protection-pipeline changes. Configure either GPG or SSH commit signing with a key registered in GitHub's `SSH and GPG keys` settings, then [enable signing](VERIFICATION.md#enable-signed-commits).

Commits that modify `BuildProtectedAvatarRecoveryPackage.ps1`, `Build/`, `.github/workflows/`, or published package artifacts should show GitHub's `Verified` badge.
