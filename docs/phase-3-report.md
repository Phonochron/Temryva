# Phase 3 verification

**PARTIAL PASS** on Phonochron/Aerunvi-02, main. Local changes are based on 897c4321b29c9d611be25c0603be0a1f5825ea0b. Publication requires separate approval. No Phase 3 run or artifact exists yet.

## Evidence

[Phase 1 run 48954054852](https://github.com/Phonochron/Aerunvi-02/actions/runs/48954054852) built b974431 on macos-15 ARM64, Xcode 16.4, Swift 6.1.2 and simulator SDK 18.5. It passed 11 package tests and delivered the ARM64 simulator archive. The user separately confirmed Phase 2 browser execution.

The local workflow passed actionlint. The shared scheme and Python helper parsed locally. Windows cannot verify Xcode compilation or simulator execution.

| Gates | Phase 3 evidence |
|---|---|
| G01–G03 | Package results, native build and ARM64 checks pending on the changed revision |
| G04–G06 | Device, runtime, UUID, boot, installation and eight-second process survival pending |
| G07 | Both persistence methods pending, no pass, fail or skip counts available |
| G08–G09 | No verified screenshots, dimensions or download yet |
| G10–G11 | Simulator ZIP, logs and test artifacts pending. No new sizes or links |
| G12 | Current evidence recorded. Update after dispatch |

## Scope and risks

The workflow, Xcode project and shared scheme include PreviewUITests.swift and scripts/ios helpers. README and the Windows guide describe operation. Official [checkout](https://github.com/actions/checkout/releases/tag/v7.0.1) and [upload-artifact](https://github.com/actions/upload-artifact/releases/tag/v7.0.2) releases replace the v4 actions that triggered the earlier Node warning.

SC-01 targets light and dark. SC-02 through SC-05 use the editor and its existing disclosure groups with temporary default rows. Cancel discards edits. SC-06 targets the initial workload preview. SC-07 and SC-08 target the scenario and settings tabs. No seeded schedule or production data changes. Accessibility matching, capture timing, appearance and simulator container discovery require verification. No product defect has been established.

After approval, dispatch on main, inspect the first failing step, download all four artifacts and visually inspect each PNG against the manifest. Record run SHA, job URL, counts, device, dimensions and artifact metadata. Launch survival alone cannot establish functional correctness.
