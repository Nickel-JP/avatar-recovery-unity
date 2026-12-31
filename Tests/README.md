# Public package regression tests

AvatarRecovery **2.0.17** passed [all 64 public EditMode tests](Results/2.0.17-Validation/summary.json) in Unity 2022.3.22f1 with VRChat SDK 3.10.6. The standalone runner uses SDK 3.10.5.

The runner verifies the signed package hash, creates test materials, textures, shaders and CSV reports, and saves the results as NUnit XML. You can run the suite without private avatar files, test helpers or product source code.

[Requirements](#requirements) · [Run locally](#run-locally) · [Coverage](#coverage) · [GitHub Actions](#github-actions) · [Distribution checks](#distribution-checks) · [Earlier results](#earlier-results)

## Requirements

- Windows, PowerShell 7.2 or newer, Git, and a licensed Unity 2022.3.22f1 installation.
- Network access to the official VRChat SDK releases, Unity Package Manager, and the pinned CoplayDev Unity MCP package. A live MCP connection is not required.
- A writable `G:\UnityTest` directory. The runner creates a dedicated project and refuses existing projects without its own marker. It never closes an already running user Editor.

The package ZIP and DLL hashes are fixed in the runner and tests. VRChat Base/Avatars 3.10.5 downloads are hash-checked before extraction. Unity Test Framework 1.1.33 and CoplayDev Unity MCP v10.1.2 are declared explicitly. A different package version needs its own reviewed test baseline; changing only a displayed version is insufficient.

## Run locally

From the repository root, use PowerShell 7:

```powershell
.\Build\Invoke-PublicUnityTests.ps1 `
  -ProjectPath 'G:\UnityTest\AvatarRecovery-2.0.17-PublicValidation' `
  -UnityPath 'C:\Program Files\Unity\Hub\Editor\2022.3.22f1\Editor\Unity.exe'
```

Use `-PrepareOnly` to create the project without starting Unity. The normal command runs the `AvatarRecovery.PublicTests` EditMode assembly with `-batchmode -nographics -runTests`. It fails if Unity returns an error, XML is absent, no tests run, a test fails, or a test is skipped.

Each run writes a new directory below `.work/PublicUnityTests/`. `results.xml`, `summary.json`, and `unity.log` are the shareable evidence files. The summary identifies the package ZIP, DLL, Unity version, dependency versions, counts, and XML hash. Files named `*.raw.*` are local diagnostics and should not be uploaded. Log sanitization removes known local paths, licensing identifiers, and environment-variable dumps; review additional diagnostics before sharing them.

## Coverage

One case checks that the built-in World Events module stays inactive in an Avatars project. The other 63 test cases cover render-queue labels and boundary values, shader reassignment, selection behavior, persistence of material properties and texture references after reimport, repeated assignment, unknown queues, missing shaders, CSV version-label preservation, older CSV columns, and empty input. Unknown queues are checked with four current queue settings under both supported policies. Material checks include 20 saved rendering properties for Blend, Cull, ZWrite, ZTest, Stencil, masks, and offsets. The checks call the packaged Editor behavior and inspect the resulting assets.

This is not the historical 517-test suite. It does not cover real-avatar recovery, large real-world-bundle completion, repeated-run memory use, original shader-file version extraction, GUI operation or appearance, SDK lower-bound decisions, or recovery from an operating-system file-write denial. Clicking Continue / Cancel on the large-file warning has not been tested in the final package's GUI. Historical local tests using private input remain separate evidence.

## GitHub Actions

The standard `verify-build.yml` workflow runs repository consistency, package self-tests, and signed update-metadata verification on a GitHub-hosted Windows runner. It is independent of the Unity suite.

`unity-public-tests.yml` runs the same public Unity script and publishes XML, a hash-linked summary, and the sanitized Unity log. It is intentionally an owner-triggered `workflow_dispatch` on `main`, using the selected commit. Public pull-request code is not automatically executed on a local computer.

Before dispatching it, supply a Windows x64 runner labeled `avatar-recovery-unity-2022` with PowerShell 7, licensed Unity 2022.3.22f1 at the default path, and `G:\UnityTest`. A runner must actually be online; adding this workflow does not itself provision or validate one. A one-job ephemeral runner can be used instead of installing a persistent service. Treat the workflow run as successful only when the Unity job ran and its artifact summary reports every test passed.

## Distribution checks

```powershell
.\Build\Test-PublicRepository.ps1
.\Build\Tests\Test-PublicRepository.Tests.ps1
.\Build\Test-UpdateManifest.ps1
```

These checks reject disagreement between the first version entry in the README, CI, package manifests, index, and update metadata. They also reject reintroduced 1.3.x ZIP/signature files and missing or mismatched indexed packages. Signature verification includes modified-signature rejection cases. None of these checks substitutes for Unity functional testing.

The repository check allows up to 1,610,612,736 bytes (1.5 GiB) of ZIP files under `packages/`, including unindexed versions. Check the full published site separately against the [GitHub Pages size limit](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits).

## Earlier results

These are local test results. To reproduce an older run, use the repository revision for that version. Release and candidate results cover different builds and test groups.

<details>
<summary>2.0.16, 2.0.15, 2.0.14, 2.0.13, 2.0.12 and 2.0.11</summary>

[2.0.16 validation results](Results/2.0.16-Validation/summary.json) cover recovery progress reporting and output comparisons.

[2.0.15 validation results](Results/2.0.15-Validation/summary.json) include checks of recovery responsiveness and FBX animation export.

[2.0.14 validation results](Results/2.0.14-Validation/summary.json) include the EditMode tests and separate checks of the Viewer and animated FBX export.

[2.0.13 validation results](Results/2.0.13-Validation/summary.json) cover the 64 EditMode tests and fresh installation and upgrade checks in ALCOM.

The [2.0.12 validation summary](Results/2.0.12-Validation/summary.json) records a local run on Unity 2022.3.22f1 with SDK 3.10.6. The standalone public runner uses SDK 3.10.5. Version 2.0.12 passed all 64 EditMode cases. A separate avatar recovery test verified all 47 source textures after import, including shared images.

The [2.0.11 validation summary](Results/2.0.11-Validation/summary.json) covers the 64-case Avatars test run, VPM package checks and separate GUI tests. The final package was checked with both SDKs at 3.10.6. A Base-only project at 3.10.5 and additional SDK version combinations were checked before the manual text was updated.

</details>

<details>
<summary>2.0.10, 2.0.9 and 2.0.8</summary>

The [local 2.0.10 run](Results/2.0.10-Validation/summary.json) passed 63 of 63 EditMode cases with SDK 3.10.5. The package manager checks used local folders. The optional TGZ was tested with Worlds SDK 3.10.6. A separate GUI test covered five avatars. Twenty inputs were checked with the bundled menu tool. Tests included disconnected assets, shared links, cycles and missing targets. The original authoring tools of the five avatars are unknown. Separately, SDK test builds from a known sample exercised the SDK alone, Modular Avatar 1.19.5, VRCFury 1.1545.0 and both with NDMF 1.15.3. The final package repeated the detailed tests for the two affected inputs.

Gesture Manager 3.9.9 ran in Unity Play Mode. We manually operated the combined sample and used the emulator's control handlers for the full set of reachable controls. We checked parameter values separately from visible changes. Six buttons had no parameter name in the input. A further 30 menus were already outside the root hierarchy and were excluded from playback totals.

We repeated both World passes on the final package with the external shader and video types installed. Four missing references accepted the matching shader in a temporary scene. We did not save those assignments or test mirror rendering. The two video clips had no matching player in the source scene or in the recovered scene. The original run and the follow-up are listed separately in the validation summary.

The signed 2.0.9 ZIP passed all 63 EditMode tests on Windows with Unity 2022.3.22f1 and VRChat Avatars SDK 3.10.5. No tests failed or were skipped. Recovery tests with local data are separate from this suite.

The 2.0.8 release ZIP passed all 63 EditMode tests locally on Windows with Unity 2022.3.22f1 and VRChat Avatars SDK 3.10.5. No tests failed or were skipped. The suite checks the signed package and shader operations. Recovery timing and World data were tested separately.

</details>

<details>
<summary>2.0.6 release and candidates C12 and C13</summary>

The signed 2.0.6 release package passed 15 targeted Unity EditMode tests in an Avatar project and 15 in a World project on Unity 2022.3.22f1, plus 30 package self-tests. The Editor tests covered completion messages, review notices, console text and output paths. They replayed a recorded warning with ten pending texture checks. They did not repeat full bundle restoration or VRChat runtime testing. [Release validation](Results/2.0.6-Validation/release.json).

The following C12 and C13 results cover earlier builds of 2.0.6.

The [2.0.6 C13 local Editor result](Results/2.0.6-Validation/summary.json) records all 218 targeted cases passed in one NUnit run on Unity 2022.3.22f1 with SDK 3.10.6, including the 63 public cases. No cases failed, were skipped or were inconclusive. Persistent assets were clean before and after the run. No independent public-only run or GitHub Actions Unity execution is claimed. A further 50 focused Mesh checks and 30 package self-tests passed separately. [Individual public cases](Results/2.0.6-Validation/public-cases.json) and [recovery scope](Results/2.0.6-Validation/recovery-summary.json) retain the artifact identities and limits. Avatar GUI/save/reimport and W03/W04 World continuation/save/reimport passed within the reported scope. The final documentation-only ZIP is tied to the same tested DLL; its changed ZIP identity is recorded separately.

The fixed C12 evidence covers supplemental recovery for six Avatar inputs, the original 69-item investigation cohort, all 96 runtime-clip cases, 100 distinct selected clips, 573 Renderers, and all 380 audio payload/settings checks. These cohorts overlap and must not be added together. The original ten targeted objects also passed explicit reimport and comparison-only rebundling checks. C12 evidence is retained as evidence for that candidate; final-candidate impact checks are reported separately.

C13 completed supplemental restoration for the large W03 World from the preserved C11 standard-restoration state. Its 1,008 Mesh objects passed checks against the original serialized fields, including payload hashes and stored flags; 1,002 used the general field check and six used the stored-flag compatibility check. Scene save/reimport preserved the inspected counts, references, and GUID. Native canonical checks, original source-field checks, remaining unresolved objects, and complete-scene equivalence are separate results. [Recovery scope, timings, and remaining limits](Results/2.0.6-Validation/recovery-summary.json).

C13 also completed a fresh real-Avatar standard and supplemental GUI flow using the permanent Additional Recovery entry after closing the normal-result dialog. The saved Prefab had no missing scripts; its body, metadata, and GUID remained unchanged through the additional pass. The original source, Avatar-compatible routing, and stored state/report were bound to that candidate. Explicit save/reimport after closing the GUI also preserved Prefab bytes, metadata, GUID, local ID, hierarchy counts, and zero missing scripts.

C13 completed standard and supplemental restoration of W04 and its separate scene save/reimport checks. All 1,009 W04 Mesh objects passed the original source-field and payload checks. The World scene inspection covered saved counts and references; it does not establish whole-scene rendering or runtime equivalence.

Both W03 and W04 retain SourceDataIntegrityVerified=false: each original bundle contains two 32-byte class-114 objects with null script references. Their raw and typed-data hashes match the retained source inventory, and the same unresolved objects predate supplemental recovery. No script type or settings are inferred. Media and reference-inventory checks passed; whole-bundle source integrity is not established. Completion and source retention do not establish a universal recovery percentage.

</details>

<details>
<summary>2.0.5 and 2.0.4</summary>

The signed 2.0.5 package passed all 177 targeted EditMode checks in the local Unity 2022.3.22f1 Editor with SDK 3.10.6, with no failures or skips. These include the 63 public shader-list cases plus separate SDK, AAO, Gesture, native-asset, media, and continuation checks. All 30 package self-tests also passed. [Public cases and package identity](Results/2.0.5-Validation/summary.json). The public-case report is the genuine Test Framework result collected through the Editor connection; it is not an XML export or a GitHub Actions Unity run. [Individual public cases](Results/2.0.5-Validation/public-cases.json).

The same signed package completed standard and supplemental restoration for six private local fixtures. All 380 audio objects reached payload checks; 378 also passed the settings check, while two retain filename-related name differences. The targeted 18 behaviours, 18 states, 25 transitions, and 32 conditions matched by unique State name before and after reimport. Source retention and partial checks are reported separately from full recovery. [Recovery validation scope](Results/2.0.5-Validation/recovery-summary.json).

The signed 2.0.4 package passed 63 public EditMode tests with SDK 3.10.5 and 30 package self-tests. A local avatar fixture was recovered, saved, and reopened with SDK 3.10.6: all 18 targeted state behaviours, 18 states, 25 transitions, and 32 conditions matched the source data, with no recovery errors or missing scripts. Existing unresolved shader references still require manual repair; this does not establish complete recovery of every bundled object. [Public test results](Results/2.0.4-20261129/summary.json) · [Recovery validation scope](Results/2.0.4-20261129/recovery-summary.json) · [NUnit XML](Results/2.0.4-20261129/results.xml)

</details>

<details>
<summary>2.0.2, 2.0.1 and 2.0.0</summary>

The signed 2.0.2 package passed 124 regression tests in the Unity 2022.3.22f1 Editor and 30 package self-tests. A real Avatar and a real World were recovered, saved, and reopened in the Editor.

The signed 2.0.1 candidate passed 124 regression tests in the Windows Unity Editor and 30 package self-tests. The 63 public cases had no failures or skips. [Public EditMode results](Results/2.0.1-20261121/summary.json) · [NUnit XML](Results/2.0.1-20261121/results.xml)

The signed 2.0.0 candidate passed 63 public EditMode tests, 39 SDK2 compatibility tests, 13 AAO bounds tests, and 9 Gesture Mask tests in the Windows Unity Editor. The package passed all 30 package self-tests. [Public results](Results/2.0.0-20261120/summary.json) · [NUnit XML](Results/2.0.0-20261120/results.xml)

</details>

<details>
<summary>1.2.x snapshots</summary>

The [local 1.2.28 snapshot](Results/1.2.28-20261108/summary.json) from 2026-11-08 records 63 passed, 0 failed, and 0 skipped tests, with [NUnit XML](Results/1.2.28-20261108/results.xml) included. The summary binds these results to the verified package ZIP and DLL. The 39 separate targeted type-reference checks and 30 package self-tests are outside this public suite and its snapshot.

The [local 1.2.27 snapshot](Results/1.2.27-20261026/summary.json) from 2026-10-26 records 63 passed, 0 failed, and 0 skipped tests, with [NUnit XML](Results/1.2.27-20261026/results.xml) and the [sanitized Unity log](Results/1.2.27-20261026/unity.log) included. A separate local EditMode run against the same signed DLL passed 13 AAO/root-bounds checks and 9 Gesture Layer mask checks. Those 22 checks and the 30 package self-tests are not part of this 63-case suite or its snapshot. The source-level .NET checks for process-stop fault injection and large-file warning decisions are also separate; they are not native-memory measurements or reproductions of operating-system process-stop failures.

The [1.2.26 snapshot](Results/1.2.26-20261024/summary.json) retains its 63-test result. Two additional Texture2DArray checks passed separately against that signed package.

The [1.2.25 snapshot](Results/1.2.25-20261023/summary.json) and [1.2.22 snapshot](Results/1.2.22-20261013/summary.json) retain their 63-test results, and the [historical 1.2.21 snapshot](Results/1.2.21-20261008/summary.json) retains its original 35-test result. These snapshots are local runs, not GitHub Actions results.

</details>
