# AvatarRecovery Update History

The [project overview](README.md#update-history) shows the latest release. The 1.3.x releases listed below were withdrawn and are included here for reference.

## Version 2.0.17 - Fewer interruptions during avatar recovery

- Avatar recovery can now finish when only the AAO inspection copy changes or becomes unreadable. If the original prefab is still intact and readable, the tool keeps it and asks you to check the meshes. This warning stays visible after automatic supplemental recovery.
- A timestamp change alone no longer stops animation binding checks when the prefab, mesh and associated metadata are unchanged.
- If recovery stops, the report distinguishes confirmed cancellation from other interruptions and shows where files were preserved when available.
- Windows, Unity 2022.3 and VRChat SDK Base 3.10.5 through 3.10.x remain supported. The signed package passed 64 EditMode tests on Unity 2022.3.22f1 with SDK 3.10.6.

[2.0.17 validation scope](Tests/Results/2.0.17-Validation/summary.json)

## Version 2.0.16 - Recovery progress after Unity imports assets

- After assets appear in the Project window, the console shows which checks are still running and when the report is being saved. The final message still distinguishes success from completion with warnings.
- In development tests, the wait from import to the final message fell from 104 to 99 seconds for one avatar and from 441 to 298 seconds for one world. Output checks matched. The world still had seven missing scripts. Neither full run was faster than its initial baseline.
- Windows, Unity 2022.3 and VRChat SDK Base 3.10.5 through 3.10.x remain supported. The signed package passed all 64 EditMode tests in Unity 2022.3.22f1 with SDK 3.10.6.

[2.0.16 validation scope](Tests/Results/2.0.16-Validation/summary.json)

## Version 2.0.15 - More responsive recovery and FBX animation checks

- Unity stays responsive more often during recovery, especially when importing many assets, checking long animation clips and saving recovery records. Import batches adjust to the time Unity takes to process them.
- **FBX Export** checks the selected objects and clips before saving. If no supported animation is available, you can cancel or export a static model. Camera focal length, focus distance and diffuse RGB curves for the first material are supported.
- Windows, Unity 2022.3 and VRChat SDK Base 3.10.5 through 3.10.x remain supported. Large scenes can still pause Unity while they open. Blender does not automatically connect diffuse color curves to shader nodes.
- The signed package passed 64 EditMode tests in Unity 2022.3.22f1 with VRChat SDK 3.10.6. Separate development checks covered World recovery and animated FBX import in Blender 4.2.1.

[2.0.15 validation scope](Tests/Results/2.0.15-Validation/summary.json)

## Version 2.0.14 - Selective recovery and animated FBX export

- Open **AvatarRecovery → AssetBundle Viewer** to browse folders and previews, then save selected assets to Unity or export individual files or a UnityPackage. Reopen saved analyses from **Temporary data**. Deleting history removes the temporary files and keeps your saved exports.
- In **FBX Export**, add objects from the Hierarchy or Project window. Choose animation clips and export bone motion and blend shapes for editing in Blender. Animation export is off by default.
- The interface and manual now support English, Japanese, Korean and Simplified Chinese. The recovery dialog tells you when no assets require additional recovery.
- Windows, Unity 2022.3 and VRChat SDK Base 3.10.5 through 3.10.x remain supported. You may still need the original scripts and shaders.
- The signed package passed all 64 EditMode tests in Unity 2022.3.22f1 with VRChat SDK 3.10.6. During development we also checked the Viewer with VRCA and VRCW files and imported animated FBX files in Blender 4.2.1.

[2.0.14 validation scope](Tests/Results/2.0.14-Validation/summary.json)

## Version 2.0.13 - FBX export for Blender and clearer recovery results

- Export selected objects or individual parts to a binary FBX directly from AvatarRecovery. Choose a destination in Settings and adjust export options in FBX Export. No additional Unity package is required.
- Keep bones, weights and blend shapes for editing, or bake the current pose. Embed textures, save them beside the FBX, or omit them. Choose which LOD and hidden meshes to include.
- Check the completion dialog or Recovery History for saved assets and any steps that remain. Open `復元内容.txt` in the output folder for a summary and the `txt` subfolder for details.
- Additional recovery is offered automatically only when a supported asset needs it and the required files are available. Manual recovery remains available from Recovery History.
- Unity built-in materials no longer appear as missing files. Exporting a Unity package preserves existing files with the same name. Missing package files are identified after an incomplete update.
- The supported SDK range is unchanged. Restored assets can still require original scripts and shaders. Check dependencies before use.
- We tested a fresh installation and an upgrade from 2.0.12 in ALCOM with VRChat SDK 3.10.6. All 66 files matched the signed package in both cases. The other nine packages kept their versions and dependencies.
- All 64 public EditMode tests passed on Unity 2022.3.22f1, along with 30 package self-tests and 24 repository tests. We exported one selected child from a two-mesh model and verified that only that mesh opened for editing in Blender 4.2.1. We did not test playback or rendering in VRChat.

[2.0.13 validation scope](Tests/Results/2.0.13-Validation/summary.json)

## Version 2.0.12 - Windows temporary paths and shared textures

- Fixed [#59](https://github.com/Nickel-JP/avatar-recovery-unity/issues/59). Windows recovery now recognizes the same temporary folder under its 8.3 short name and long name. You can keep your existing TEMP and TMP settings.
- Detailed verification now lets Unity process input while reading large font data. On one World sample, the longest interval between Editor updates during additional recovery fell from 16.92 to 3.37 seconds. Results vary by project and system.
- Shared textures are saved once. Recovery now waits for Unity to finish importing them before checking each reference. In a test avatar, all 47 source textures passed detailed verification. Edits made during recovery were preserved in a separate test.
- Existing animation repair stays enabled. A remaining floating-point difference above 0.00005 alone no longer stops recovery. Open the file named in the completion notice, normally `AnimationCurveDifferences.txt`, in the recovery folder. Each entry identifies the clip, largest observed absolute difference, time, component, path and fileID. If you edited a previous report, check for a numbered file.
- A missing reference or event, a change to an integer value, an invalid number, a cancellation or a failed save still requires attention. Check the recovery report for missing external dependencies before retrying.
- If a new World project is still initializing the Worlds SDK, wait for Unity to finish compiling and reloading scripts, then retry. Avatar projects do not need the Worlds SDK.
- Tested fresh local installs and upgrades from 2.0.11 with VCC and ALCOM on Unity 2022.3.22f1 and VRChat SDK 3.10.6. Both retained the installed SDK and companion package versions. The supported SDK range is unchanged.
- All 64 EditMode tests passed. Both avatar samples passed recovery and reload checks. Worlds can still require external types, references or shaders. On one sample the original AudioLink shader was unavailable and Unity reported a rendering error. The tests did not verify rendering with missing dependencies. Check the recovery report and review the scene in Unity.

[2.0.12 validation scope](Tests/Results/2.0.12-Validation/summary.json)

## Version 2.0.11 - Built-in World Events and SDK detection

- World Events is now included in the signed ZIP. No extra download is needed. The built-in module stays inactive for avatar-only projects and when the separate module is present.
- Check SDK versions and switch between Automatic and Disabled under Settings → World Events. The setting applies only to the current project. Section 2.1 of the in-app manual explains setup and migration in English and Japanese.
- Close Unity, refresh your repository in VCC or ALCOM and select 2.0.11. If the old module is installed, remove **AvatarRecovery World Events** in Unity Package Manager to switch to the built-in version.
- The main package supports stable VRChat SDK Base versions from 3.10.5 up to, but excluding, 3.11.0. Built-in World Events requires matching Base and Worlds releases starting at 3.10.6 within that range.
- All 64 EditMode cases passed on Unity 2022.3.22f1. Local VPM checks matched all 66 files on a fresh install and an upgrade from 2.0.10. We verified both manual languages, per-project switching and SDK detection in Unity.
- In one World, both recovery passes finished with four unresolved mirror references and two clips requiring external assets. The report remained `Success=false`. Twelve Compute Shaders still need review. No in-client playback is claimed.

[2.0.11 validation scope](Tests/Results/2.0.11-Validation/summary.json)

## Version 2.0.10 - Recovery reports and World input events

- Prevented an incorrect warning when the input already contains Expression Menus outside the avatar's Root Menu. These menus remain separate. The tool does not insert new links. Missing submenu targets and mismatched references still require review.
- The check covers controls and links retained after a build, including merged menus, shared submenus and multiple pages. It cannot reconstruct the original setup of a build tool if that information is absent from the bundle.
- Recovery reports distinguish missing external dependencies from references lost while saving. If old output lacks the original reference records, run standard recovery again from the original data.
- Compute Shader candidates remain unchanged when only their names or kernel dimensions match. Review them before use.
- The separately signed World Events module resolves the input event errors observed with Worlds SDK 3.10.6. Avatar projects do not require it.
- On Windows, use Unity 2022.3.22f1 and VRChat SDK Base 3.10.5 or later, below 3.11.0. Close Unity, refresh the repository in VCC or ALCOM and select 2.0.10.
- Fixed an incomplete texture check for a Unity built-in material. The detailed pass now checks the original and output references when the material report identifies the shader but lacks the output IDs.
- If Unity reports different bone bounds after loading a Mesh, detailed validation also compares the saved minimum and maximum coordinates with the source. Edited assets remain protected.
- All 63 EditMode tests passed. Local VPM installation and upgrade from 2.0.9 retained 34 existing preferences and left 6 unset. VCC and ALCOM were tested with the earlier menu build.
- Across five avatar recoveries, detailed validation cleared 8,017 pending checks and 7 partial controller checks. All 518 native texture checks passed. Two meshes were preserved as possibly edited and two stopped at identity checks. Independent comparisons confirmed the tested geometry and skinning data on all four.
- SDK-only, Modular Avatar, VRCFury and combined samples retained the expected menu links and parameters. The recovered combined sample passed SDK Build & Test after the original SDK shaders were assigned to the test clone. In-client interaction was not verified.
- In Gesture Manager 3.9.9, we checked 741 reachable controls across five recovered avatars. All 570 buttons and toggles with assigned parameters produced the expected immediate values. One toggle returned to its previous value within three frames. Its settings matched the input, but the cause remains unconfirmed.
- In a World tested with World Events, four mirror references remained unresolved after both recovery passes. Two video clips had curves but no matching player in the scene. Check these assignments in Unity before use. The report still showed `Success=false`.
- An independent comparison matched all 12 Compute Shaders in that World to local builds, including the programs for 49 kernels. The recovery report still asks for review. GPU output and in-client playback were not tested.

[2.0.10 validation scope](Tests/Results/2.0.10-Validation/summary.json)

Older ZIPs and signatures remain available from GitHub Releases for [2.0.0](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.0), [2.0.6](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.6), [2.0.7](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.7). Use these links for archived versions.

## Version 2.0.9 - Smoother recovery and reference checks

- Keeps the Editor responsive during more of additional recovery by splitting asset lookups, file checks and large texture comparisons across updates. Recovery time depends on the project.
- Rechecks BlendShape interpolation near zero-value holds, preserves the original clip if a replacement fails and avoids redundant imports of unchanged textures.
- Checks World preload references against Unity's built-in assets. Unresolved links remain visible in the recovery report.
- Requires Windows, Unity 2022.3.22f1 and VRChat SDK 3.10.5 to below 3.11.0. Close Unity, refresh the repository in VCC or ALCOM and select **2.0.9**.
- The repository keeps the latest three versions in its VPM index. For the archived 2.0.5 ZIP and signature, use [GitHub Release v2.0.5](https://github.com/Nickel-JP/avatar-recovery-unity/releases/tag/v2.0.5) instead of the old Pages links.
- The signed ZIP passed 30 package checks and 63 Unity EditMode tests. Normal and additional recovery completed for two avatars and a World. No CS0006 errors or unresolved World objects were reported. All 243 checked animation clips matched the reference output and all 432 material slots matched the original data.
- Normal recovery is synchronous and can keep the Editor busy for several minutes. The longest update gaps during additional recovery were 573 ms and 528 ms for the avatars and 174 ms for the World. The World test ran in batch mode. The VCC and ALCOM interfaces were not tested.

## Version 2.0.8 - Recovery stability and asset fidelity

- Removes a bundled Editor plug-in. During recovery testing, the installed package stayed in its original folder. Unrelated Unity assemblies no longer reference the Editor assembly automatically.
- Restores the Cubemap reference in supported World lighting data. Ambiguous references are preserved and reported for review.
- Splits long scans across Editor updates and distinguishes cancellation from a failed recovery.
- Supports Windows, Unity 2022.3.22f1 and VRChat SDK 3.10.5 to below 3.11.0. Close Unity, refresh the repository in VCC or ALCOM and select **2.0.8**.

**Verification.** All 30 package self-tests and 63 local EditMode tests passed. Two Avatar inputs and one World input completed both recovery passes. The Avatar cancellation and retry test passed. No CS0006 errors were observed in these runs. The World reopened with its scene descriptor and object placement intact.

**Known limitations.** Large projects can still pause during additional recovery. The longest observed gaps between Editor updates were 3.436 seconds and 0.945 seconds for the two Avatar inputs. One restored BlendShape clip still had a small interpolation difference near a zero-value hold. The recovery runs included warnings. Review the recovery report and check animation playback before publishing recovered content.

## Version 2.0.7 - Editor update

- **Added AvatarLockPicker**
  Select a folder restored with AvatarRecover to detect and analyze lock systems within the avatar and find the passcode.
- **Added CopyrightCheckBypass**
  Bypasses the copyright confirmation prompt during upload without displaying it. This option can be toggled on or off in Settings.

- Keeps initial VRChat SDK consent under the user's control.
- Retains the Unity 2022.3.22f1 and VRChat SDK 3.10.5 to below 3.11.0 requirements from 2.0.6.
- Compiled with Unity 2022.3.22f1 and passed all 30 package self-tests. End-to-end Avatar and World recovery tests were not repeated for this release.

## Version 2.0.6 - Recovery Fidelity and Validation

- Repairs Controller masks, empty motions, Behaviour references, and recovered clip-name handling while preserving existing asset identities and later user edits.
- Distinguishes Avatar and World inputs using their declared format and internal bundle/SDK evidence before applying dedicated recovery steps.
- Preserves supported image faces, mip levels, settings, references, and audio settings, and improves additional restoration of the targeted original objects.
- Avoids an Editor crash during additional recovery of Worlds containing large Mesh data. Retains complete payload comparisons and rejects invalid saved-field matches.
- Shows the recorded VRCA or VRCW build platform in the console. Conflicting or unreadable records show Unknown.
- Improves animation clip and audio recovery. Saved results remain available when individual assets need review.
- Restores the English Additional Recovery prompt after successful standard recovery. Optional texture checks remain in the English console and report. Missing references and incomplete required assets still receive a review notice.
- Keeps Shader Lists and manual shader assignment available. Settings retain Manual as the default for supplemental recovery.
- Rechecks saved Avatar and World output paths before starting recovery when the fields were left unchanged.

The signed 2.0.6 release package passed 15 targeted Unity EditMode tests in an Avatar project and 15 in a World project on Unity 2022.3.22f1, plus 30 package self-tests. The Editor tests covered completion messages, review notices, console text and output paths. They replayed a recorded warning with ten pending texture checks. They did not repeat full bundle restoration or VRChat runtime testing.

Original shaders, custom scripts, and full rendering or playback may require manual work. Close Unity, refresh the repository in VCC or ALCOM, then update AvatarRecovery to 2.0.6.

## Version 2.0.5 - Standard and Supplemental Recovery

- Separates standard restoration from the optional supplemental pass and detailed validation. Manual is the default; Automatic is available in Settings.
- Adds an always-visible Additional Recovery section in File Recovery. Select an earlier result and continue without reopening the completion dialog; recovery-history entries retain the same action.
- Fixes unchanged imported images and audio being excluded from supplemental restoration. Records both asset data and import metadata while preserving later user edits.
- Preserves partial mip chains, texture settings, and saved references for supported textures and cubemaps. Reduces repeated texture-import work without omitting content checks.
- Corrects cancellation propagation, isolated bundle ownership, saved Scene references, and shader-list matching for multiline and Unicode names while keeping existing shader-list formats and manual assignment.
- Removes a Unity Console error while validating non-readable built-in textures.
- The signed package passed 177 local EditMode checks, including the 63 public shader-list tests, and all 30 package self-tests. See the verification scope below for what these checks establish.

Supplemental-pass completion is not a guarantee that every bundled object has passed all content, reference, playback, or rendering checks. Missing source data and unavailable original shaders or custom scripts can still require manual work. A universal 99% recovery claim is not made.


## Version 2.0.4 - Animator and Media Recovery

- Fixes missing Animator states and transitions, including references to VRChat state behaviours.
- Recovers supported missing textures and audio after standard extraction while preserving existing assets and import settings. Ambiguous matches remain unchanged.
- Keeps unresolved source data for inspection and reports remaining recovery gaps.
- Preserves the existing shader-list, manual shader reassignment, and SDK script-reference workflows. Original shader and custom script reconstruction are not added.
- Passed 63 public EditMode tests and 30 package self-tests. A local avatar fixture retained all 18 targeted state behaviours, 18 states, 25 transitions, and 32 conditions after save and reimport in Unity 2022.3.22f1. Existing unresolved shader references still require manual repair.

## Version 2.0.3 - Tool Layout Update

- Tool layout update.

## Version 2.0.2 - Recovery Error Messages and Menu Icon Matching

- Reports missing, empty, and in-use input files before recovery and explains when an export contains no recoverable assets.
- Preserves existing files when a destination cannot be created and stops a retry while a previous external process has not been confirmed to exit.
- Checks for missing recoverable images after the standard restoration steps and keeps files that Unity cannot import with their metadata when they can be moved safely.
- Removes the fixed size caps on Expression Menu icon matching. Unity, .NET, and available memory determine the usable sizes.
- Passed 124 regression tests and 30 package self-tests. A real Avatar and a real World were recovered, saved, and reopened in Unity 2022.3.22f1.

## Version 2.0.1 - WAV Import Fix

- Fixed a WAV import failure caused by zero size values in the RIFF and audio data headers of recovered 16-bit PCM AudioClips.
- AvatarRecovery corrects the two size values on the import copy. The PCM samples and asset metadata are preserved.
- Verified all 238 previously failing WAV files from the same VRCA in Unity 2022.3.22f1. The PCM payloads matched byte for byte, and all files imported as AudioClips.

## Version 2.0.0 - Recovery Console and Texture Fidelity

- The recovery screen shows the current file and keeps the last recovered file name in the fixed header after the input list clears.
- Errors appear in red at the bottom of the recovery console, with the affected step and the reported cause. Errors from earlier files remain visible if recovery continues.
- Click a log line to select it. Use Shift to select a range and Ctrl to select or deselect individual lines. Right-click the selection to copy its plain text.
- The console shows live AssetRipper output and RAM, dedicated VRAM, and Windows commit usage. A reading above 90% displays a warning while recovery continues.
- Large Texture2DArray layout corrections use a Rust worker. The PNG and Unity metadata are validated as a pair. Supported float textures and HDR cubemaps retain their original precision.

## Version 1.2.28 - Legacy SDK Script References

- Improved recovery of verified legacy SDK2 PipelineManager references and PipelineManager-derived components. Blueprint ID cleanup identifies the component type and preserves unrelated component IDs and additional fields.
- SDK script matching now checks the original assembly as well as the full type name, preventing a same-named type from another assembly from being selected. Unrecognized or ambiguous references remain unresolved with a warning.
- Rejected malformed or duplicate Script references before Blueprint ID cleanup, preserving the output when the reference cannot be verified.
- This update does not convert all SDK2 components or SDK2 event logic to SDK3 or Udon.

## Version 1.2.27 - AAO Recovery and Large-File Safety

- Fixed validation of AAO meshes hidden by fully zero-scale bones without changing their original scales, mesh data, or BlendShape weights. The additional handling applies only to the verified zero-scale case. Corrected missing-root-bone handling while preserving renderer bounds and geometry.
- Gesture Layer recovery now prefers the mask retained by the recovered avatar descriptor. When no usable retained mask exists, it uses a verified Hands Only mask or creates one; existing controller masks remain unchanged.
- Added a Continue / Cancel warning before a recovery batch containing any single file of 500 MB or larger (500,000,000 bytes). The threshold applies to each file, not the combined batch size. Large inputs can require much more memory and temporary storage than their file size.
- If an external process cannot be confirmed stopped, recovery now retains its temporary output and stops subsequent processing, the remaining batch, and automatic retries. Cleanup errors no longer discard the recorded stop state. The result explains how to check the process before retrying.

## Version 1.2.26 - Texture2DArray Recovery

- Removed the fixed 16384-pixel and 1 GiB limits from Texture2DArray image correction and corrected array layouts using the original dimensions. Unity, the operating system, and available memory still limit supported sizes.
- Fixed transparent-pixel RGB loss in uncompressed arrays, recovered missing HDR arrays, and improved material references. Improved matching for arrays with identical or normalized names and prevented confusion with CubemapArray assets.
- Preserved other recovery behavior, including Texture3D, ordinary Texture2D, and shader queues. AssetRipper and its original extracted files remain unchanged.

## Version 1.2.25

- Minor bug fixes

## Version 1.2.24 - UnityAssetBundle Recovery

- Added a UnityAssetBundle category for files with any extension, or no extension, whose header starts with `UnityFS\0`. These files use AssetRipper and have a separate output folder. Existing `.vrca`, `.vrcw`, `.vrcp`, and `.vrcap` files keep their existing recovery routes.
- UnityAssetBundle recovery supports scenes and individual assets without requiring a prefab. It skips avatar-specific pose, AAO, Gesture Layer, and Expression Menu post-processing. Updated the English and Japanese Manual, settings, and recovery history for the new category.
- Reduced unnecessary recovery stops when an older or unrecognized PipelineManager type prevents Blueprint ID cleanup. Recovery continues with a warning; check and clear any remaining Blueprint IDs before uploading.
- Recovery is classified as failed when AssetRipper reports an error or the final output contains only JSON data. Cancellation, invalid input, and incomplete saves remain separate outcomes. Recoverable post-processing problems produce warnings, with rollback limited to the affected assets where possible.
- Increased the shader queue-reading limit to 1800 seconds. Skipping or timing out this step leaves unavailable queues marked as unknown and allows recovery to continue.
- Improved texture-array correction for long paths, incomplete image data, and failed image or metadata writes. Preserved the existing 1 GiB decoded-image limit, output dimensions, and pixel layout.

## Version 1.2.23 - Large Array Texture Recovery

- Fixed recovery stopping during texture-array correction when the decoded image exceeded 512 MiB. Images up to 1 GiB are now accepted within the existing 16384-pixel output dimensions, with every slice and pixel preserved.
- Reduced temporary image copies, improved reading large compressed inputs, and corrected Japanese error text in the correction tool.
- Updated the English and Japanese in-app Manual to match the current recovery workflow, Shader Lists, render-queue handling, backups, settings, and troubleshooting.

## Version 1.2.22 — Shader Reassignment with Unknown Queues

- Fixed selected material shader reassignment being skipped when the original render queue is unknown or invalid, including older ShaderReports without queue data.
- Unknown queues now keep the material's current queue setting by default. Users can still choose the assigned shader's default. Unknown queue data does not cause reassignment to be skipped or automatically rolled back; reports continue to show unknown source values accurately.
- Preserved material properties, including Blend, Cull, ZWrite, ZTest, Stencil, color, UV settings, and texture references. A kept shader-default queue setting uses the assigned shader's default rather than guaranteeing the same numeric drawing order.
- Set the shared VRChat SDK Base requirement to `>=3.10.5 <3.11.0`, matching the validated SDK environment. Avatar and World projects remain supported; update older SDK installations before installing 1.2.22.

## Repository maintenance — 2026-10-08

- Corrected the latest README version heading so the unchanged 1.2.21 package recognizes 1.2.21 as current and offers an update to 1.2.20 installations. Refreshed the legacy update metadata to 1.2.21.
- Removed the seven withdrawn 1.3.x ZIP files and their signatures from the current package directory, reducing ZIP storage from about 1,006 MB to 527 MB. Existing supported 1.2.x package files are unchanged. Historical Git objects are retained.
- Added public synthetic-input EditMode tests, a repeatable Windows runner, and separate Unity workflow configuration.
- Added CI checks for version agreement, signed update metadata, withdrawn downloads, and package size.

## Version 1.2.21 — Shader Version Detection

- Fixed Shader Lists displaying unrelated conversion values or SDK versions as the original shader version.
- Improved reading version labels containing attributes, multiline declarations, or escaped quotes. Missing or conflicting version information is shown as unknown instead of choosing an unsupported value.
- Existing ShaderReports remain readable. Recover again into an empty output folder to regenerate incorrect version labels; existing reports and restored materials are not rewritten automatically.
- Preserved material settings, render queues, shader reassignment, and Unity 2022.3.22f1 / VRChat SDK 3.10.5 compatibility.

## Version 1.2.20 — Material Settings and Render Queues

- Fixed custom render queues being reset during shader reassignment while preserving recovered material settings and texture references.
- Added numeric render queue display from source-bundle data, including when the original shader is unavailable. Unknown values remain clearly marked; users can choose the assigned shader's default queue or skip the material.
- Kept skipped materials unchanged and separated assignment/save failures from success, including native Unity file-write failures. Shader reassignment does not automatically roll back changes.
- Corrected 3D texture dimensions and pixel layout. Direct recovery now reports references it cannot persist and recommends AssetRipper instead of completing with invalid shader or runtime-texture references.
- Preserved compatibility with older reports and Unity 2022.3.22f1 / VRChat SDK 3.10.5. Recover again into an empty output folder to generate reports containing queue metadata.

## Version 1.2.19 — Shader Version Visibility

- Added a collapsible version label beneath Original Shader in Shader Lists when a recognizable version remains in a recovered shader property's display text. Reports created before this update continue to load and show an unknown version when no version metadata was recorded.
- Aligned the Material, Original Shader, Match, and Path columns while preserving the `_ShaderReport` folder and three report-file entry points. Existing shader-name identification and manual shader reassignment are unchanged.

## Version 1.2.18 — Mesh Import Reliability

- Fixed recoveries that completed without an error while some avatar meshes remained invisible in Unity.
- Preserved mesh references and the existing shader assignment workflow. Use an empty output folder to recover an avatar again; previously restored folders are not changed automatically.

## Version 1.2.17 — Recovery References and Live Progress

- Improved AnimatorController recovery for external states, transitions, shared structures, BlendTrees, and synchronized-layer overrides while preserving their settings and source references.
- Improved animation binding recovery and handling of valid empty clips, reducing unnecessary rejection of recoverable assets.
- Reduced confusing asset-name warnings while retaining checks for broken references and preserving meaningful original names.
- Added an English progress console with colored outcomes, persistent version information, the selected filename, and per-file log reset. The Run button sits above the console, which fills the remaining panel space.
- Renamed File Select to File Recovery (ファイル復元) and updated the related help text.
- Preserved Avatar, World, Prop, and Avatar Parts recovery, Shader Lists, backup, history, and settings workflows.

## Version 1.2.16 — Recovery Reliability and Lighter Logging

- Improved recovery of Animator states with Behaviours and synchronized layers while preserving their settings and references.
- Fixed recovery stopping because unrelated script types in different assemblies share the same name.
- Improved Animation post-processing consistency and reduced unnecessary recovery rejection. AssetRipper selection no longer silently switches to direct recovery.
- Removed Shader Error Fix and Auto-Reassign Shaders, including their saved settings. Shader Lists and its report output remain unchanged.
- Aggregated routine logs and removed unnecessary routine stack traces while preserving warnings and errors. Direct recovery now shares one asset retrieval within each operation.
- Known limitations: direct recovery can still encounter Material GUID errors; reported Unity shutdowns remain under investigation. This update does not claim to fix every crash.

## Version 1.2.15 — Avatar Parts and Shader Name Copy

- Added `.vrcap` support as a separate Avatar Parts category, with file import, preview, recovery history, and a dedicated output folder.
- Preserved avatar-part poses by skipping avatar-only pose and Gesture Layer adjustments.
- Added right-click Copy Shader Name to the Original Shader column in Shader Lists, including full-length names and shaders not installed in the project.
- Preserved existing Avatar, World, and Prop recovery, settings, and history compatibility.
- Components unavailable in the project remain subject to the existing Missing Scripts setting.

## Version 1.2.14 — Avatar and World Project Compatibility

- Restored AvatarRecovery version selection and installation in both VCC/ALCOM Avatar projects and World projects.
- World projects no longer need the Avatars SDK package just to install AvatarRecovery; Avatar-only features remain available when the Avatars SDK is present.
- Preserved the version 1.2.13 recovery workflow and AnimatorController reference correction.

## Version 1.2.13 — AnimatorController Reference Recovery

- Fixed recovered AnimatorControllers that could keep transitions pointing to states outside the controller.
- Prevented Console errors such as `AnyState -> Default` reporting that the destination state does not exist in the controller.
- Preserved the version 1.2.12 recovery workflow, bundled AssetRipper, AAO compatibility, Expression Menu recovery, shader recovery, and Missing Script handling.

## Version 1.2.12 — Bundled AssetRipper

- Bundled AssetRipper 1.3.14 and the related files required for it to run.
- Removed separate AssetRipper downloads, arbitrary version selection, path settings, and external executable discovery. AvatarRecovery now uses only the bundled version.
- Extracts the bundled files under the Unity project's `Library/AvatarRecovery` folder on first use, outside Unity's imported Assets and script assemblies.
- Preserved the version 1.2.11 recovery workflow, AAO compatibility, Expression Menu recovery, shader recovery, and Missing Script handling. No HotSwap or animation-performance changes are included.

## Version 1.2.11 — AAO Recovery Reliability

- Fixed recurring recovery failures for valid AAO-generated avatar layouts that do not require conventional skinning data.
- If an AAO repair candidate cannot be accepted, recovery now keeps the original Raw prefab only when that prefab can be reloaded successfully.
- Kept the version 1.2.10 workflow and compatibility. HotSwap and animation-processing changes from the withdrawn 1.3.x line are not included.

## Rollback to 1.2.10

- Restored version 1.2.10 as the current supported public release because of reliability issues reported in later versions.
- Existing 1.3.x installations are not downgraded automatically.

## Version 1.3.6 — Expression Menu Icon Compatibility

- Fixed a recovery failure where valid PNG icons in restored Expression Menus could be rejected because Unity represents the loaded image using a different compatible texture format.
- Expression Menu icon verification now compares the resulting RGBA pixels instead of rejecting a normal Unity texture solely because of its storage format.
- Kept output-path, existing-file, and image-size boundaries while allowing Unity-readable icon formats to complete normal recovery.
- Preserved the HotSwap-separated package layout and the Unity 2022.3.22f1 / VRChat SDK 3.10.4 environment from version 1.3.5.

## Version 1.3.5 — HotSwap Separation and SDK 3.10.4

- Removed Avatar and World HotSwap from the Unity package and kept AvatarRecovery focused on normal Avatar, World, and Prop recovery.
- HotSwap will be distributed separately as a desktop application.
- Preserved normal recovery, Expression Menu recovery, AAO compatibility, shader recovery, preview, and VRCA auto-backup workflows.
- Removed the dedicated HotSwap Unity environments from the package, reducing package size and import work.
- Fixed recovery failures when valid AssetRipper output omits folder `.meta` files; only missing folder metadata is completed, while file metadata and final-output integrity checks remain strict.
- Updated compatibility to VRChat SDK 3.10.4 and Unity 2022.3.22f1.

## Version 1.3.4 — AAO and Shader Recovery Safety

- Fixed cases where recoverable AAO-optimized avatars and some older avatar layouts were rejected by integrity checks.
- Improved shader restoration safety so ambiguous, duplicate, and unresolved candidates are not guessed; multi-material updates are accepted only when the complete set can be verified.
- Preserved the existing `Shaders.txt` and `MaterialShaderMap` workflow.
- Strengthened temporary-output and final-output handling so unverified results are not adopted when file state cannot be confirmed safely.
- Restored Unity rendering state after texture-read failures to prevent follow-on Editor issues.
- Kept the published Avatar and World HotSwap behavior and compatibility unchanged.

## Version 1.3.3 — Low-Spec HotSwap Reliability

- Avatar HotSwap now keeps waiting while the dedicated Unity environment is making valid progress, including slower PCs and first-time preparation.
- Temporary file, access, and connection failures are retried, while incomplete previous attempts are recovered without interfering with an active run.
- Thumbnail and input-file problems are reported before startup with clear guidance in the HotSwap window.
- The existing VCC, ALCOM, and VRChat SDK login workflow is unchanged. Run HotSwap from a Unity Editor where VRChat SDK login is already confirmed; the official VRChat consent confirmation may still appear when required by the SDK.
- No folder deletion, SDK replacement, or additional login setup is required for this update.

## Version 1.3.2 — HotSwap Reliability and Performance

- Fixed an issue that could prevent the dedicated Avatar HotSwap Unity environment from being prepared.
- Fixed a compatibility issue that could reject recoverable older or unusually structured Avatar bundles during Avatar HotSwap validation.
- Existing incomplete or outdated dedicated environments are safely prepared again without requiring users to delete folders or replace SDK files manually.
- Preserved login handoff, Worker startup and resume behavior, and the existing alternate recovery flow.
- Reduced World HotSwap processing time while preserving the existing workflow, validation, and recovery behavior.
- Added drag-and-drop input for Avatar and World thumbnails and VRCA/VRCW files while keeping the existing Browse buttons.
- Renamed the dedicated Unity displays and template assets so Avatar and World HotSwap environments are easier to identify.
- Kept normal recovery, Expression Menu recovery, and the version 1.3.1 AAO improvements unchanged.
- Use the existing `Prepare dedicated Unity for HotSwap` or Avatar HotSwap action normally; no additional recovery steps are required.

## Version 1.3.1 — AAO Recovery Reliability and Faster Animation Processing

- Expanded compatibility with valid AAO-generated mesh layouts that could previously be rejected as damaged.
- When an AAO repair candidate cannot be adopted safely, recovery now continues with the verified reloadable Raw prefab instead of rolling back the whole result. Recovery still stops if the original prefab itself cannot be reloaded safely.
- Reduced repeated AnimationClip discovery and import work. In the validation VRCA, total recovery time improved by about 13.8% and post-extraction processing by about 46%; actual results vary by avatar and system.
- Preserved the existing per-clip Face animation separation, animation references, naming behavior, and recovered avatar appearance in regression validation.
- Kept the existing public VPM repository URL.

## Version 1.3.0 — Avatar and World HotSwap

- Added Avatar and World HotSwap workflows that use a dedicated, validated Unity 2022.3.22f1 and VRChat SDK 3.10.2 environment for build and upload operations.
- Reduced repeated processing and file-copy overhead. Under the same validation conditions, Avatar HotSwap completed about 12% faster and World HotSwap about 3.5–7% faster than the previous baseline; actual results vary by project and system.
- Added a cleanup preview and explicit approval step. Cleanup stops without deleting data if the selected targets change after preview.
- Improved interrupted-job recovery, completion records, worker shutdown, snapshot cleanup, and VRChat session safety.
- Included the validated SDK content required by the dedicated HotSwap environment, avoiding an additional SDK download during HotSwap setup.
- Kept the existing public VPM repository URL.

## Version 1.2.10 — AAO Recovery Compatibility Hotfix

- Fixed the AvatarRecovery 1.2.9 regression that incorrectly rejected valid AAO-generated meshes without active Bone Weights.
- Preserved strict root-bone, used-bone, and prefab-reference validation for meshes that use Bone Weights.
- Published the fix as version 1.2.10 so VCC and ALCOM retrieve the corrected package instead of reusing a cached 1.2.9 package.

## Recent Older Releases

### Version 1.2.9 — Expression Menu Recovery Compatibility

- Preserved the existing recovery path for VRCA files whose Expression Menus are already restored by AssetRipper.
- Added recovery for Expression Menus that previously appeared as Missing after extraction.
- Verified restored Root Menus, SubMenus, controls, parameters, and icons in both the final and Raw prefabs before accepting the result.
- Kept incomplete or unsupported Menu results from replacing the normal AssetRipper output.
- Preserved AAO-optimized avatar detection, mesh repair, and Pose Reset protection.
- Known limitations:
  - Expression Menu recovery can only use Menu, SubMenu, icon, and reference data that remains in the VRCA. If required data is missing, corrupt, ambiguous, or unsupported, the normal AssetRipper result is preserved and the Menu may remain Missing.
  - If AAO evidence has been removed or a safe pose cannot be determined uniquely, Pose Reset is skipped. AvatarRecovery cannot reconstruct an already damaged baked pose or the creator's original AAO authoring setup from information that is no longer present.
  - Bone Weights that are structurally valid but semantically incorrect cannot always be identified or reconstructed automatically.
  - Extreme BlendShape values or combinations outside the avatar's normal authored range can still cause clipping or disappearing geometry.
  - Very large AAO-optimized avatars can require substantially longer validation time and may temporarily appear unresponsive while checks are running.
  - The Raw prefab is the AssetRipper-extracted state before AvatarRecovery's repair steps; it is not the creator's original Unity prefab.
  - Source data that was never stored in the VRCA, such as original FBX/PSD files, Modular Avatar or NDMF authoring setup, and source scripts, cannot be recovered.
  - When recovery cannot be verified safely, AvatarRecovery does not guess or overwrite the normal result; manual repair may still be required.

### Version 1.2.8 — Editor Responsiveness

- Reduced Unity Editor stalls while selecting recovery files or folders by moving native selection and folder enumeration away from the Editor's main thread.
- Added selected files to the queue incrementally so large selections no longer block the AvatarRecovery window for one long operation.
- Reduced repeated work in recovery history rendering, AssetRipper path discovery, and background-image loading.
- Improved native dialog cleanup when selection is cancelled, scripts reload, or Unity closes.
- Preserved the existing extraction and recovery pipeline, including Face animation selection and Blueprint ID cleanup.

### Version 1.2.7 — Multi-Select and Console Compatibility

- Added Windows-native multi-selection for recovery files and source folders; hold Ctrl while selecting individual items to add them to the existing batch queue.
- Improved AvatarRecovery's Console logging so it no longer changes the logging configuration used by other Unity Editor tools.
- Kept the existing color-coded Console presentation while consolidating each batch result into one `[Batch Extraction Complete]` entry with a pink title and green details.
- Preserved existing recovery behavior, including Face animation selection and Blueprint ID cleanup.

### Version 1.2.6 — GitHub/Discord and Recovery Stability

- Renamed the `GitHub` tab to `GitHub/Discord` and added the official AvatarRecovery Community Server for update announcements, bug reports, and community support.
- Added the latest three update entries from the official repository, manual reload, original/Japanese display, and offline cache support.
- Added installed/latest AvatarRecovery and Unity version information to the File Select tab and moved batch results to the Unity Console.
- Fixed incorrect GUID-conflict detection that could block a repeated restore when no live conflicting asset remained.
- Improved prefab post-processing so affected prefabs are skipped safely while Blueprint ID cleanup and existing Face animation selection behavior remain intact.
- If version 1.2.6 was installed previously, refresh the repository in VCC or ALCOM and reinstall 1.2.6 to receive the finalized package.

### Version 1.2.5 — Long-Running Extraction Stability

- Fixed long-running AssetRipper extraction being reported as failed while it was still making progress.
- After 60 minutes, processing now continues and asks the user to choose `Wait` or `Cancel` instead of stopping automatically.
- Choosing `Wait` keeps the extraction running and shows the continuation prompt again after another 60 minutes.
- Improved cancellation reliability, failure diagnostics, and temporary-output safety.

### Version 1.2.4 — Language, GitHub, and Manual

- Added `AvatarRecovery → Language → Japanese / English` to the Unity menu.
- Kept the `Language` menu label unchanged regardless of the selected language.
- Synchronized menu selection with the language control inside the tool and persisted the selected language.
- Added a `GitHub` information tab with English and Japanese guidance and a direct link to the official repository.
- Renamed the Unity menu entry to `AvatarRecovery → Manual` and added a complete English manual while retaining Japanese.
- Synchronized the manual window title and content with the language selected from either the Unity menu or the tool window.
- Updated the manual to match the current folder import, avatar backup, preview, and Shader Lists interfaces.
- If version 1.2.4 was already installed, refresh the repository in VCC or ALCOM and reinstall 1.2.4 to receive the finalized package.

### Version 1.2.3 — Menu Visibility Cleanup

- Streamlined the AvatarRecovery menu by hiding two maintenance entries.
- Retained the underlying PhysBone・Contact reference check and Scene cleanup behavior for internal and automatic use.

### Version 1.2.2 — Long Asset Path Fix

- Fixed AssetRipper transaction commits that appended a suffix to an already long asset filename and exceeded NTFS's 255-character component limit.
- Switched transaction and GUID-repair temporary files to short sibling names while preserving same-directory replacement semantics.
- Extended long-path-safe handling to Script, AnimationClip, Material, and GUID-conflict `.meta` processing.

### Version 1.2.1 — Security Boundary Correction

- Clarified the security guarantees and limitations of the distributed package.
- Removed protection behavior that did not provide the intended security value.
- Strengthened release verification and regression coverage.
- Updated user-facing guidance so supported assurances and user responsibilities are easier to understand.

### Version 1.2.0 — Recovery Stability and Failure Guidance

- Improved the reliability of the main recovery workflow while preserving its existing behavior.
- Added failure dialogs that show the failure reason and a recommended resolution when extraction, recovery, or automatic backup processing cannot continue.
- Fixed a Unity startup issue that could incorrectly prevent AvatarRecovery from running.
- Updated the VPM index so the active public package line points to 1.2.0.

### Version 1.1.20 — Shader Lists Selection and Match Sorting

- Added visible-row select all / clear controls to the `Material -> Shader` view in Shader Lists.
- Added Match / Mismatch display filters. When neither filter is selected, both matching and mismatching rows are shown.
- Added sorting options to keep original order, show matching shaders first, or show mismatching shaders first.
- Updated the VPM index so the active public package line points to 1.1.20.

### Version 1.1.19 — Project-Scoped Recovery History

- Recovery history is now saved per Unity project instead of as a shared editor-wide list.
- Reopening the same Unity project keeps its recovery history available.
- Recovery history is capped to the latest 20 successful restores.
- Updated the VPM index so the active public package line points to 1.1.19.

### Version 1.1.18 — Recovery History Serialization Fix

- Fixed a Unity Console warning where opening recovery history after a successful restore could report duplicate serialized field names.
- Recovery history now loads safely after restore operations in protected package builds.
- Updated the VPM index so the active public package line points to 1.1.18.

### Version 1.1.17 — Unity Startup Domain Reload Fix

- Restored AvatarRecovery's Unity Console log handler before assembly reload and Editor quit so old-domain handlers are not left behind.
- Avoided caching a transient startup failure when Unity reports the packaged DLL path late during domain reload.
- Updated the VPM index so the active public package line points to 1.1.17.

### Version 1.1.16 — Restore History Foldout

- Added a `復元履歴` / `Recovery History` foldout below the Avatar / World / Prop file groups in the File Select tab.
- Successful restores are recorded with the restored name, original file extension, output location, file size, and restore time.
- Added sorting by restore order, file size, and extension order `.vrca` / `.vrcw` / `.vrcp`.
- Recovery history rows display labels such as `RestoredName [.vrca]` and jump to the restored asset or output folder when clicked.
- Updated the VPM index so the active public package line points to 1.1.16.

### Version 1.1.15 — Unity Startup Verification Fix

- Fixed a Unity startup failure where the packaged Editor DLL could throw `System.Security.VerificationException` with `Invalid instruction target ffffffb7`.
- Added a final IL branch validation step to the protected package build so invalid branch targets fail the build instead of reaching Unity.
- Updated the VPM index so the active public package line points to 1.1.15.

### Version 1.1.14 — Script Report Output and Release Verification

- Added `_ScriptReport/Scripts.md` output for restored assets.
- The script report lists source file information, blueprint / Unity version summaries, detected script names, stub GUIDs, original `.cs.meta` relative paths, resolved MonoScript GUIDs, referring asset paths, fixed reference counts, and unresolved script entries.
- Clarified that the script report identifies script references and metadata; it does not restore C# source code.
- Added public verification steps for ZIP SHA-256 hashes and DLL Authenticode signer thumbprints.
- Added lightweight GitHub Actions checks for PowerShell syntax, package self-tests, and published GitHub Pages artifacts.
- Updated the VPM index so the active public package line points to 1.1.14.

### Version 1.1.13 — AvatarRecovery Help Window

- Added `AvatarRecovery > AvatarRecovery説明書` to the Unity menu.
- Added a scrollable Unity EditorWindow titled `AvatarRecovery の使い方`.
- Rendered the maintainer help document in a Unity Editor-friendly layout with styled headings and readable body text.

### Version 1.1.12 — Face_Emo AnimationClip Name Sanitization

- Added `AnimationClipNameSanitizer` so Face_Emo can safely create assets from recovered clips.
- Replaces `/`, `\`, Windows-invalid filename characters, and control characters in `AnimationClip.name`.
- Shortens overly long clip names with a stable hash suffix.
- Runs after animation binding restoration and before `Face_Anima` sorting.

### Version 1.1.11 — Expression Animation Binding Restore

- Added `AnimationClipBindingRestorer`.
- Restores hashed Transform paths such as `path_0x...` to real prefab-relative paths where they can be resolved.
- Restores `blendShape.<uint>` property names to real SkinnedMeshRenderer blendShape names where they can be resolved.
- Runs before `Face_Anima` sorting so expression tools see the repaired bindings.

### Version 1.1.10 — Face_Anima Automatic Sorting

- Added automatic sorting for expression-like AnimationClips into `Face_Anima`.
- Uses expression signals such as `blink`, `eye`, `mouth`, `viseme`, `vrc.v_`, and common Japanese expression terms.
- Requires at least two expression signals before moving a clip, reducing false positives.
- Keeps ambiguous clips in `Animations`.
- Moves assets through Unity's `AssetDatabase` instead of manually moving files or `.meta` files.

### Version 1.1.9 — AAO / Avatar Optimizer Safety

- Added automatic detection for avatars that appear to use AAO / Avatar Optimizer.
- Skips PoseResetter automatically when AAO / Avatar Optimizer usage is detected.
- Added a manual file-menu checkbox to force PoseResetter skip when automatic detection is not enough.
- Preserved the existing `.vrca` recovery flow when AAO / Avatar Optimizer is not detected.

### Version 1.1.8 — File Preview Button Label

- Changed the per-file preview button label from Japanese `情報表示` / English `View Info` to `File Preview`.
- Updated the VPM index so the active public package line points to 1.1.8.

### Version 1.1.7 — Scene AssetBundle Info View Stability

- Fixed `View Assets Info` so scene-only `.vrcw` AssetBundles do not call Unity's GameObject asset loading path.
- Scene-only bundles now show scene paths and asset names without logging `This method cannot be used on a streamed scene AssetBundle`.
- Updated the VPM index so the active public package line points to 1.1.7.

### Version 1.1.6 — EditorWindow Serialization Stability

- Fixed Unity EditorWindow serialized field-name collisions after release processing.
- Added a build-time check that fails if EditorWindow fields collapse to duplicate names during release processing.
- Updated the VPM index so the active public package line points to 1.1.6.

## Older Releases

### Version 1.1.5 — Signed Release Artifacts

- Added self-signed Authenticode signing for the distributed Editor DLL.
- Added SHA-256 checksum output for the package ZIP and DLL.
- Added detached signatures for the package ZIP, checksum file, and VPM index.

### Version 1.1.4 — Tool License Display

- Added the full AvatarRecovery license text to the tool-side License view.
- Kept third-party license notices visible in the Unity Editor UI.

### Version 1.1.2 — Package Maintenance

- Updated the VPM package and repository metadata for the 1.1.2 release.
- Preserved Unity message methods, VRC SDK callback types, package metadata, and VPM index fields for compatibility.

### Version 1.1.1 — MissingScriptSearch Add Row and Foldout Defaults

- MissingScriptSearch target input now uses an Add-style ObjectField row instead of a large drag-and-drop box.
- GameObject / Prefab scan targets can still be added by dragging onto the Add row or selecting an object.
- File Select keeps the Avatar / World / Prop foldout headers visible, but the groups start collapsed instead of always expanded.

### Version 1.1.0 — DLL Package and v1.1.0 UI Cleanup

- UI names were organized around `AvatarRecovery`, `View Assets Info`, and `Run`.
- File Select now opens Avatar / World / Prop groups by default.
- `View Assets Info` can show scene-only `.vrcw` bundle information even when no GameObject preview is available.
- Preview camera distance is clamped to avoid unusably close views.
- `Shader Error Fix` wording replaces the old pink-material wording.
- The Shader Lists viewer no longer shows a dedicated `MaterialShaderMap.txt` tab.
- The old diagnostics tab and automatic diagnostics path were removed.
- A `Logs` tab exports the latest batch result as TXT, Markdown, or CSV.
- First-use consent was added. Choosing not to agree disables the tool UI but does not delete files.
- MissingScriptSearch drag-and-drop now adds targets instead of replacing the previous target.
- The package license changed to AvatarRecovery Custom License for v1.1.0 and later.

### Version 1.0.11 — Removed the File Select Add Row

This update keeps the 1.0.10 file grouping UI and removes the low-visibility `Add` object field row.

- Removed the `Add` row from the File Select tab.
- Kept file addition through `Browse File...` and `Add from Folder...`.
- Preserved the `Avatar (.vrca)`, `World (.vrcw)`, and `Prop (.vrcp)` foldout groups.
- Preserved the existing batch extraction, preview, removal, and restore routing behavior.

### Version 1.0.10 — File Select Add Field and Type Foldouts

This update reorganizes the File Select tab without changing the recovery pipeline.

- Replaced the large file drop box with a Shader Lists-style `Add` object field row.
- Kept drag-and-drop support for `.vrca`, `.vrcw`, `.vrcp`, and folders containing those files on the `Add` row.
- Split the selected file list into `Avatar (.vrca)`, `World (.vrcw)`, and `Prop (.vrcp)` foldout groups.
- Keeps all three foldouts closed by default.
- Preserved the existing batch extraction, preview, removal, and restore routing behavior.

### Version 1.0.9 — Safer Scene Missing Prefab Cleanup

This update improves cleanup for stale Scene objects that Unity reports as missing prefab instances after restoration.

- Recognizes Unity's `Missing Prefab with guid: ...` suffix when matching old restored Scene placements.
- Matches strong VRChat blueprint fragments such as `avtr_`, `wrld_`, and `prop_` in legacy Scene object names.
- Automatically saves cleaned Scenes only when they had no unsaved changes before cleanup.
- Warns users to save manually when a cleaned Scene was already dirty or has no saved path.
- Added `AvatarRecovery → 現在のSceneのMissing Prefab配置を削除` for confirmed cleanup of stale objects already left in open Scenes.

### Version 1.0.8 — Color-Coded Original Shader Match Status

This update adds a color-coded match indicator to the `Material → Shader` viewer.

- Added a `Match` column beside the original shader name.
- Shows a green check mark when `Shader.Find(originalShaderName)` returns a shader whose `name` exactly matches the original shader name.
- Shows a red check mark when the shader is missing or the found shader name is not an exact match.
- Added tooltips to explain each match or mismatch result.

### Version 1.0.7 — Material Shader Reassignment from Shader Lists

This update publishes the Material-row shader reassignment workflow as a new VPM version so VCC and Unity Package Manager can detect it without relying on same-version cache invalidation.

- Added Material-row checkboxes in the `Material → Shader` viewer.
- Added the `選択したマテリアルにシェーダーを再割り当て` action directly below the search field.
- Reassigns only when `Shader.Find(originalShaderName)` returns a shader whose `name` exactly matches the original shader name.
- Skips missing shaders, mismatched shader names, and missing materials without throwing.

### Version 1.0.6 — Prop Recovery as a Third File Type

This update adds `.vrcp` as a formal third recovery type while preserving the existing `.vrca` avatar and `.vrcw` world paths.

- Added `.vrcp` file selection, folder-add, drag-and-drop, preview, and batch extraction support.
- Added a separate default output folder: `Assets/AvatarRecovery/Restored Prop data`.
- Recognized `prop_` blueprint IDs and shortened prop restore names, for example `Campfire by VRChat [prop_49fec698]`.
- Skipped avatar-only PoseResetter and Gesture Layer Mask fixing for Prop restores.
- Disabled only the AvatarDescriptor-required diagnostic check for Prop auto-diagnostics while keeping material and Missing Script diagnostics active.
- Kept Script GUID fixing, Shader GUID fixing, Missing Script policy, prefab selection/renaming, and shader reports active for Prop restores.

### Version 1.0.5 — Short Restored Names and Long-Path-Safe Shader Reports

This update fixes a Windows path-length failure where `Shaders.txt` could be generated but `MaterialShaderMap.txt` / `.csv` failed with `DirectoryNotFoundException` in long VCC project paths.

- Changed restored folder and prefab names to a shorter, identifiable format such as `AvatarName [avtr_XXXXXXXX]` (placeholder values).
- Meaningful source names keep the avatar name and author when available; weak placeholder names such as `___`, `__data`, or `Unknown` are omitted.
- Added warnings when a restored name exceeds 80 characters or when a generated report path exceeds 240 characters. The restore continues after warning.
- Changed newly generated shader report folders to fixed `_ShaderReport` folders to avoid duplicated long names like `RestoredName of Shaders`.
- Kept existing `RestoredName of Shaders` and `List of Shaders` report folders readable for backward compatibility.
- Changed `Shaders.txt`, `MaterialShaderMap.txt`, and `MaterialShaderMap.csv` writes to the same long-path-safe writer path.
- Updated shader list viewer and diagnostics text to point users to `_ShaderReport`.
- Fixed VRCA Preview material errors when shader auto-reassignment is disabled by forcing preview-only material copies to use a fallback shader in `lilToon > Poiyomi > Standard` order.

### Version 1.0.4 — Material Shader Map and Missing Expression Menu Warning

This update adds a material-to-original-shader report for restored materials, plus explicit warnings for restored avatar prefabs whose `Expressions > Menu` reference could not be resolved.

- Added the `AvatarRecovery → Shader一覧を開く` viewer for opening generated `List of Shaders` reports inside Unity.
- The shader list viewer now uses a Unity-standard foldout/ObjectField style list for drag-and-drop source management.
- Multiple `List of Shaders` folders can be added to the viewer, and the visible report can be switched with per-list checkboxes.
- Material names in the viewer can ping the corresponding restored `.mat` asset in the Unity Project window.
- Changed newly generated shader report folders from the shared `List of Shaders` name to `RestoredName of Shaders`, for example `mameron of Shaders`.
- Existing `List of Shaders` folders remain readable by the shader list viewer for backward compatibility.
- Added `RestoredName of Shaders/MaterialShaderMap.txt` and `RestoredName of Shaders/MaterialShaderMap.csv`.
- The material shader map records each material name, material path, original shader full name, shader fileID, shader GUID, and resolution status.
- The map is collected before any optional shader auto-reassignment, so it records the original restored `.mat` shader reference even when auto-reassignment is enabled.
- Shader names are resolved by matching `.mat` `m_Shader` GUIDs against AssetRipper-exported `.shader.meta` stub GUIDs.
- Unity built-in shader references such as `guid: 0000000000000000f000000000000000` are resolved from fileID where possible, for example `Legacy Shaders/Particles/Additive`.
- `Auto-Reassign Shaders (SARS)` remains default OFF.
- Added a diagnostics check for unresolved `VRCExpressionsMenu` references in restored prefabs.
- Added an automatic Unity Console warning after AssetRipper/SARS extraction when the final prefab still points to a missing Expression Menu GUID such as a `deadbeef` placeholder.
- The warning explains that this usually means AssetRipper/SARS could not restore the `VRCExpressionsMenu` asset body from the extracted data, and that Avatar Recovery cannot perfectly reconstruct the original menu hierarchy, labels, icons, or ordering without the original menu asset.
- Recommended recovery path: reassign the menu from the original UnityPackage/project/backup, or create an empty `VRCExpressionsMenu` only to clear the Missing field.
- Fixed a VRCA Preview issue where invalid `Renderer.bounds` values from broken or unusual bundles could send `{ NaN, NaN, NaN }` to Unity's internal `Preview Scene Camera`.
- The preview camera now skips non-finite renderer bounds and sanitizes camera angle, target, and distance before rendering.

### Version 1.0.3 — SDK Compatibility Stabilization

This update prevents Avatar Recovery Unity from causing a Base-only VRChat SDK upgrade in existing projects.

- Changed the VPM dependency for `com.vrchat.base` from `>=3.10.0 <3.11.0` to `>=3.7.0 <3.11.0`.
- This avoids the broken mix of `VRChat SDK - Worlds 3.7.6` with `VRChat SDK - Base 3.10.3` that can trigger `VRCWorldBuilder` initialization errors.
- Added a Unity Console warning when `VRChat SDK - Base` and `VRChat SDK - Avatars` / `VRChat SDK - Worlds` are installed on different version lines.
- Kept all previously published VCC versions available in `index.json`.

### Version 1.0.2 — World Project Install Support

This update made the package installable in VRChat World projects while preserving Avatar project behavior.

- Removed the mandatory `com.vrchat.avatars` VPM dependency.
- Updated the editor assembly definition so it no longer directly references `VRC.SDK3A` / `VRC.SDK3A.Editor`.
- Reworked `VRCAvatarDescriptor` usage through reflection / serialized access where needed.
- Allowed World projects to skip Avatar-only environment checks instead of logging a hard Avatar SDK error.
- Updated package metadata and documentation to describe both `.vrca` and `.vrcw` recovery use cases.

### Before VPM Version 1.0.0 — Important Pre-Release Stabilization

These fixes were completed before the public VPM `1.0.0` package line. They are included in every published VCC version from `1.0.0` onward.

- Added the AssetRipper-based recovery pipeline and Avatar Recovery Unity's original C# post-processing flow.
- Added script GUID recovery for SDK components such as avatar descriptors and pipeline-related scripts.
- Added shader GUID recovery, shader detection, and `List of Shaders/Shaders.txt` output for manual material repair.
- Added the `Auto-Reassign Shaders` option so users can choose between preserving original shader references for manual reassignment or automatically rewriting material shader references.
- Added Missing Script cleanup and a dedicated Missing Script search/removal workflow.
- Added safer prefab selection so the tool does not blindly use the first prefab exported by AssetRipper.
- Added prefab renaming so restored prefabs are named after the original `.vrca` / `.vrcw` file when possible.
- Added pose-reset safety handling to prevent risky `PoseResetter` results from being applied unconditionally to the final production prefab.
- Added raw pose backup / pose reset candidate storage so pose-reset decisions can be inspected without losing the original imported pose data.
- Added cleanup for stale prefab artifacts before copying newly extracted assets, reducing leftover raw prefab confusion between repeated restores.
- Added long path, UTF-8, atomic file replacement, temporary directory retry cleanup, and resource leak fixes from production-debug review.
- Added batch extraction, cache scanning, cancelable progress, preview tooling, diagnostics, and more detailed Console summaries.
