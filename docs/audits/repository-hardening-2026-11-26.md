# Muzzle hardening on 2026-11-26

The review starts at public main commit `2d508d338537a25f000170c8bb4dc10ef3d75aeb`. It covers the public CLI, initialization, manifest and policy inputs, runner lifecycle, loop and session state, report output, retention, installer, and quality workflow. Historical evaluation artifacts, generated workspaces, the existing report schemas, and package version were kept out of the implementation scope.

| Priority | Finding | Correction |
|---|---|---|
| P0 | The caller's Kujo module roots were eligible while loading the installed CLI. | The launcher isolates its imports and preserves the caller's module settings for workflow processes. |
| P0 | An installer failure could leave a broken launcher or a partially replaced version. Managed parent symlinks were unchecked. | Reject unsafe managed paths, serialize installations, stage complete contents, and publish the launcher last. Preserve custom files on a force reinstall. |
| P1 | A manifest or state read could open a special file. Loop commands repeatedly opened and validated the same history. | Open bounded regular metadata beneath the project. Reuse one loop-state scan, reject multiple active loops, and use rooted atomic writes. |
| P1 | The JSON output path reread the persisted report and could produce a different receipt. | Reuse the same serialization for the report and stdout. |

The current source requires Kujo 1.4.0. The previous published release remains available for older runtimes. Loop mutations retain the existing one-writer contract. Workflow code retains its normal working directory, environment, and sibling dependencies. The installation lock serializes installers using the same prefix. A forced termination that skips cleanup can leave the installation lock for operator inspection.

## Verification

- Baseline `make quality` passed with official Kujo 1.6.0, including 25 Python regressions.
- Candidate `make quality` passed with checksum-verified official Kujo 1.4.0 and development 1.10.0. Each run covered shell syntax, module checks, wrapper/process/installer gates, and 28 Python regressions.
- Focused fixtures cover isolated launcher imports and preserved workflow environment, nonregular and oversized manifests, ambiguous loop state, installer failure before publication, version directory symlinks, and symlinked library parents.
- In an 80-file loop history with 32 entries per file and the active file sorted last, ten alternating samples after two warmups produced medians of 13,511 ms before and 6,865 ms after on the same Intel Mac with official Kujo 1.4.0. The normalized JSON receipt was identical with SHA-256 `cf0f3070b85314065c5831aad7b3f7de41b5c2c4225dce2e6087c23496208dd8`.
