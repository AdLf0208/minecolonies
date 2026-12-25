# Working on a native Horizon mod

> **Build/test is hosted only:** use `ports/tools/gh-slice.sh` (`test/github-actions-<mod>`);
> the workflow runs fmt/clippy/test, package x2 + check/fits + e2e and uploads `hmod-package-<runid>`;
> `mirror` deploys the `.hmod`. Do not run local cargo/build/test/e2e; see `../_shared/github-actions-pipeline.md`.

Read README.md and compatibility.json before editing. Keep this repository
separate from Horizon and horizon-mixins. The crate is a **flat SDK package**
(mod API `0.2`): `src/lib.rs` is the crate root, `src/runtime.rs` is the pure
logic and must stay byte-identical unless a slice deliberately changes a rule,
and `src/support.rs`/`src/parts.rs` hold the glue and the `EntityPart`. Never
edit `assets/` or `data/` by hand — `tools/assemble_content.py` and
`tools/gen_assets.py` produce them, and both have a `--check`.
