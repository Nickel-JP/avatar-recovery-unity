# AvatarRecovery Unity

Restore supported Unity AssetBundles in Avatar and World projects on Windows. [Select individual assets in the Viewer](#assetbundle-viewer). [Export selected objects to FBX for Blender](#fbx-export-for-blender).

## Supported languages
- English
- 日本語
- 中文
- 한국어

As the developer of this tool is Japanese, Japanese is generally given priority. If some content has not yet been translated into your supported language, please wait until it becomes available.

**[Stable release 2.0.17](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.17)** · [Update history](#update-history)

## Install

Choose your package manager to add the repository.

[![Add to VCC](https://img.shields.io/badge/VCC-Add%20Repository-2563eb?style=for-the-badge&logo=unity&logoColor=white)](https://nickel-jp.github.io/avatar-recovery-unity/add/)

[![When adding a package in ALCOM](assets/badges/when-adding-package-in-alcom.svg)](https://nickel-jp.github.io/avatar-recovery-unity/add/alcom/)

Open your Avatar or World project in VCC or ALCOM and install **Avatar Recovery**.

Close Unity, refresh the repository in VCC or ALCOM and select **2.0.17**.

VCC and ALCOM list the three newest supported versions. The withdrawn 1.3.x ZIPs are excluded from the current package directory. Their changelog entries and historical Git copies are retained.

[ALCOM](https://booth.pm/ja/items/6448396) is a cross-platform open-source alternative to VRChat Creator Companion, built on [vrc-get](https://github.com/vrc-get/vrc-get).

### World Events is now included

Starting with 2.0.11, install or update Avatar Recovery only. Unity loads the built-in Editor module for compatible World projects. It helps the Worlds SDK read TextMeshPro input selection events, including outside recovery. Avatar projects do not need the Worlds SDK.

Open **Settings → World Events** to see the detected SDK versions and status. **Automatic** requires matching stable Base and Worlds releases from 3.10.6 up to, but excluding, 3.11.0, with Udon, the UDON scripting define and TextMeshPro available. Choose **Disabled** to turn off the built-in module for this project. Unity reloads scripts after you change this setting.

**Upgrading from the separate 2.0.10 module**

If you installed the old module, it takes priority. Remove only **AvatarRecovery World Events** in **Window → Package Manager**, then choose **Automatic**. Remove the old module before uninstalling the Worlds SDK. See **AvatarRecovery → Manual** for the World Events upgrade steps.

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
- [2.0.17 SHA-256 checksum](checksums/com.nickel-jp.avatar-recovery-2.0.17.sha256.txt)
- [2.0.16 SHA-256 checksum](checksums/com.nickel-jp.avatar-recovery-2.0.16.sha256.txt)
- [Code-signing certificate](certificates/avatar-recovery-self-signed-code-signing.cer)

## Standard and Supplemental Recovery

Start standard recovery from **File Recovery**. After it finishes, review the summary. When the dialog offers **Start additional recovery**, select it to try to recover the remaining assets or choose **OK** to close the dialog.

To continue later, use the **Additional Recovery** section near the top of File Recovery. Select the restored data and click **Additional Recovery...**. The same button is available inside **Recovery History**. Keep the original file, restored output, and continuation data.

In **Settings → Additional Recovery**, choose **Manual** or **Automatic**. Manual is the default. Automatic starts supplemental recovery only if there are eligible assets and the required recovery data is available. You can start detailed validation from Recovery History. Supplemental work can take several minutes to 30 minutes or more, depending on the bundle and system.

After the additional pass, review `復元内容.txt` and the files in `txt` for missing items, preserved edits and limits on verification.

## AssetBundle Viewer

Open **AvatarRecovery → AssetBundle Viewer** and drop in one supported bundle. Select a folder or individual assets. Leave **Include dependencies** on to keep references such as textures used by materials. You can start selecting items while the Viewer checks dependencies. Saving becomes available when the check finishes.

**Save to Unity** writes to `Assets/AvatarRecoveryViewer` or a folder inside it. **Export** writes individual files or a UnityPackage outside the project. The Viewer has its own input and history, separate from File Recovery.

Click **Temporary data** to check disk usage, reopen a conversion or delete selected entries. Completed analyses remain in `Library/AvatarRecoveryViewer` until removed. Back up any assets you need before deleting the project's Library.

## FBX Export for Blender

In **AvatarRecovery → Open Window → FBX Export**, drag GameObjects or prefabs into **Add** or the object list. Check a parent to include its descendants or choose individual parts. No extra Unity package is required.

Choose the output folder in **Settings → FBX Export**. In **Advanced settings**, choose the origin, LOD, skinning and texture options. Textures are embedded by default. If you choose **External folder**, keep the adjacent `_Textures` folder with the FBX.

To include motion, enable **Include animations** and use **Add from Animator** or assign a root and a clip. Choose **Keep rig** for bones and include blend shapes for facial expressions. **Bake current pose** exports a static shape without bones, weights or shape keys.

In Blender, import the FBX with animation enabled. Open the Action Editor to select a clip and use Material Preview to check textures. If the selected clips have no supported curves, you can cancel or export a static model. Camera focal length and focus distance are supported. Blender imports diffuse RGB curves for the first material but does not automatically connect them to the Base Color input of a shader node. Unity shaders, Animator transitions, events and material swaps are not exported.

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

### Version 2.0.17 - Fewer interruptions during avatar recovery

- Avatar recovery can now finish when only the AAO inspection copy changes or becomes unreadable. If the original prefab is still intact and readable, the tool keeps it and asks you to check the meshes. This warning stays visible after automatic supplemental recovery.
- A timestamp change alone no longer stops animation binding checks when the prefab, mesh and associated metadata are unchanged.
- If recovery stops, the report distinguishes confirmed cancellation from other interruptions and shows where files were preserved when available.
- Windows, Unity 2022.3 and VRChat SDK Base 3.10.5 through 3.10.x remain supported. The signed package passed 64 EditMode tests on Unity 2022.3.22f1 with SDK 3.10.6.

[2.0.17 validation scope](Tests/Results/2.0.17-Validation/summary.json) · [View the full update history](UPDATE_HISTORY.md)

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
