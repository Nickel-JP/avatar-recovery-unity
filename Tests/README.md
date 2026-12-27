# Public package regression tests

This suite exercises the AvatarRecovery 2.0.13 Editor package. It creates synthetic inputs at runtime and does not require product source, private test helpers, or avatar files.

## Requirements

- Windows, PowerShell 7.2 or newer, Git, and a licensed Unity 2022.3.22f1 installation.
- Network access to the official VRChat SDK releases, Unity Package Manager, and the pinned CoplayDev Unity MCP package. A live MCP connection is not required.
- A writable `G:\UnityTest` directory. The runner creates a dedicated project and refuses existing projects without its own marker. It never closes an already running user Editor.

The package ZIP and DLL hashes are fixed in the runner and tests. VRChat Base/Avatars 3.10.5 downloads are hash-checked before extraction. Unity Test Framework 1.1.33 and CoplayDev Unity MCP v10.1.2 are declared explicitly. A different package version needs its own reviewed test baseline; changing only a displayed version is insufficient.

## Run locally

From the repository root, use PowerShell 7:

```powershell
.\Build\Invoke-PublicUnityTests.ps1 `
  -ProjectPath 'G:\UnityTest\AvatarRecovery-2.0.13-PublicValidation' `
  -UnityPath 'C:\Program Files\Unity\Hub\Editor\2022.3.22f1\Editor\Unity.exe'
```

Use `-PrepareOnly` to create the project without starting Unity. The normal command runs the `AvatarRecovery.PublicTests` EditMode assembly with `-batchmode -nographics -runTests`. It fails if Unity returns an error, XML is absent, no tests run, a test fails, or a test is skipped.

Each run writes a new directory below `.work/PublicUnityTests/`. `results.xml`, `summary.json`, and `unity.log` are the shareable evidence files. The summary identifies the package ZIP, DLL, Unity version, dependency versions, counts, and XML hash. Files named `*.raw.*` are local diagnostics and should not be uploaded. Log sanitization removes known local paths, licensing identifiers, and environment-variable dumps; review additional diagnostics before sharing them.

## Coverage

One case checks that the built-in World Events module stays inactive in an Avatars project. The other 63 test cases cover render-queue labels and boundary values, shader reassignment, selection behavior, persistence of material properties and texture references after reimport, repeated assignment, unknown queues, missing shaders, CSV version-label preservation, older CSV columns, and empty input. Unknown queues are checked with four current queue settings under both supported policies. Material checks include 20 saved rendering properties for Blend, Cull, ZWrite, ZTest, Stencil, masks, and offsets. The checks call the packaged Editor behavior and inspect the resulting assets.


The [2.0.13 validation summary](Results/2.0.13-Validation/summary.json) identifies the signed package and the checks performed on it. The standalone public runner uses SDK 3.10.5.

The [2.0.12 validation summary](Results/2.0.12-Validation/summary.json) records a local run on Unity 2022.3.22f1 with SDK 3.10.6. The standalone public runner uses SDK 3.10.5. Version 2.0.12 passed all 64 EditMode cases. A separate avatar recovery test verified all 47 source textures after import, including shared images.

The [2.0.11 validation summary](Results/2.0.11-Validation/summary.json) covers the 64-case Avatars test run, VPM package checks and separate GUI tests. The final package was checked with both SDKs at 3.10.6. A Base-only project at 3.10.5 and additional SDK version combinations were checked before the manual text was updated.

The [local 2.0.10 run](Results/2.0.10-Validation/summary.json) passed 63 of 63 EditMode cases with SDK 3.10.5. The package manager checks used local folders. The optional TGZ was tested with Worlds SDK 3.10.6. A separate GUI test covered five avatars. Twenty inputs were checked with the bundled menu tool. Tests included disconnected assets, shared links, cycles and missing targets. The original authoring tools of the five avatars are unknown. Separately, SDK test builds from a known sample exercised the SDK alone, Modular Avatar 1.19.5, VRCFury 1.1545.0 and both with NDMF 1.15.3. The final package repeated the detailed tests for the two affected inputs.

Gesture Manager 3.9.9 ran in Unity Play Mode. We manually operated the combined sample and used the emulator's control handlers for the full set of reachable controls. We checked parameter values separately from visible changes. Six buttons had no parameter name in the input. A further 30 menus were already outside the root hierarchy and were excluded from playback totals.

We repeated both World passes on the final package with the external shader and video types installed. Four missing references accepted the matching shader in a temporary scene. We did not save those assignments or test mirror rendering. The two video clips had no matching player in the source scene or in the recovered scene. The original run and the follow-up are listed separately in the validation summary.

The signed 2.0.9 ZIP passed all 63 EditMode tests on Windows with Unity 2022.3.22f1 and VRChat Avatars SDK 3.10.5. No tests failed or were skipped. Recovery tests with local data are separate from this suite.

The 2.0.8 release ZIP passed all 63 EditMode tests locally on Windows with Unity 2022.3.22f1 and VRChat Avatars SDK 3.10.5. No tests failed or were skipped. The suite checks the signed package and shader operations. Recovery timing and World data were tested separately.

The signed 2.0.6 release package passed 15 targeted Unity EditMode tests in an Avatar project and 15 in a World project on Unity 2022.3.22f1, plus 30 package self-tests. The Editor tests covered completion messages, review notices, console text and output paths. They replayed a recorded warning with ten pending texture checks. They did not repeat full bundle restoration or VRChat runtime testing. [Release validation](Results/2.0.6-Validation/release.json).

The [2.0.6 C13 local Editor result](Results/2.0.6-Validation/summary.json) records all 218 targeted cases passed in one genuine NUnit run, including the 63 public cases. Failures, skips, and inconclusive cases were zero. No independent public-only run or GitHub Actions Unity execution is claimed. A further 50 focused Mesh checks and 30 package self-tests passed separately. [Individual public cases](Results/2.0.6-Validation/public-cases.json) and [recovery scope](Results/2.0.6-Validation/recovery-summary.json) retain the artifact identities and limits. Avatar GUI/save/reimport and W03/W04 World continuation/save/reimport passed within the reported scope. The final documentation-only ZIP is tied to the same tested DLL; its changed ZIP identity is recorded separately.

The [2.0.5 local Editor result](Results/2.0.5-Validation/summary.json) records 63 public cases passed, 0 failed, and 0 skipped against the signed DLL with SDK 3.10.6. It was collected through the Unity Test Framework Editor connection inside a 177-case local run. [Individual public cases](Results/2.0.5-Validation/public-cases.json). An NUnit XML export and a GitHub Actions Unity run are not claimed for this record.

The [2.0.4 local result](Results/2.0.4-20261129/summary.json) records 63 passed, 0 failed, and 0 skipped against the signed DLL in Unity 2022.3.22f1 with SDK 3.10.5. [NUnit XML](Results/2.0.4-20261129/results.xml). A separate SDK 3.10.6 avatar-fixture run checked targeted Animator recovery, save, and reimport; its [sanitized summary](Results/2.0.4-20261129/recovery-summary.json) retains the unresolved quality diagnostics. It is not part of the 63 public tests.

The [2.0.1 GUI result](Results/2.0.1-20261121/summary.json) records 63 passed, 0 failed and 0 skipped against the signed DLL. [NUnit XML](Results/2.0.1-20261121/results.xml)

The [2.0.0 GUI result](Results/2.0.0-20261120/summary.json) records 63 passed, 0 failed and 0 skipped against the signed DLL. [NUnit XML](Results/2.0.0-20261120/results.xml)

The [local 1.2.28 snapshot](Results/1.2.28-20261108/summary.json) from 2026-11-08 records 63 passed, 0 failed, and 0 skipped tests, with [NUnit XML](Results/1.2.28-20261108/results.xml) included. The summary binds these results to the verified package ZIP and DLL. The 39 separate targeted type-reference checks and 30 package self-tests are outside this public suite and its snapshot.

The [local 1.2.27 snapshot](Results/1.2.27-20261026/summary.json) from 2026-10-26 records 63 passed, 0 failed, and 0 skipped tests, with [NUnit XML](Results/1.2.27-20261026/results.xml) and the [sanitized Unity log](Results/1.2.27-20261026/unity.log) included. A separate local EditMode run against the same signed DLL passed 13 AAO/root-bounds checks and 9 Gesture Layer mask checks. Those 22 checks and the 30 package self-tests are not part of this 63-case suite or its snapshot. The source-level .NET checks for process-stop fault injection and large-file warning decisions are also separate; they are not native-memory measurements or reproductions of operating-system process-stop failures.

The [1.2.26 snapshot](Results/1.2.26-20261024/summary.json) retains its 63-test result. Two additional Texture2DArray checks passed separately against that signed package.

The historical 1.2.21 result snapshot retains its original 35-test count and package identity. The current runner and test source are pinned to 2.0.13; use the corresponding repository revision to repeat an older suite.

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
