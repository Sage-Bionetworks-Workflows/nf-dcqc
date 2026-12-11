## Project

Thin Nextflow process wrappers around the external `dcqc` CLI (from the `py-dcqc` container). Most modules map to one `dcqc` subcommand: `create-targets`, `create-tests`, `create-process`, `compute-test`, `create-suite`, `combine-suites`, `update-csv`. Exceptions: `run_process.nf` runs the `${command}` string built by `create_process.nf` directly, not a fixed subcommand; `dcqc_version.nf` calls `dcqc --version`, a flag rather than a subcommand; `localize_samplesheet.nf` and `restore_urls.nf` run `bin/samplesheet_urls.py` to swap samplesheet urls for local paths and back (pipeline plumbing, not QC logic).

## Conventions

- The actual QC logic lives in the `py-dcqc` repo/container, not here — keep these modules as thin wrappers and don't add business logic to them.
- Every process here carries `label 'dcqc'` in addition to a size label. The `withLabel:dcqc` block in `conf/base.config` centrally sets the `py-dcqc` container (`ghcr.io/sage-bionetworks-workflows/py-dcqc`, pinned to a specific version tag — not `:latest`) for all of them. There is deliberately no `SYNAPSE_AUTH_TOKEN` secret: the `nf-synapse` plugin downloads Synapse files in the head job, and these processes only read local copies. Never add `container`/`secret` directives directly on these processes — it would fight the centralized override. To change the image or its version, edit the tag in that `conf/base.config` block only — it's the single source of truth, so the exact tag is deliberately not restated here.
- No per-module `versions.yml` emission (unlike typical nf-core modules). `dcqc_version.nf` reports the `py-dcqc` container's own version, which is a separate concern from the pipeline-wide version report handled by `CUSTOM_DUMPSOFTWAREVERSIONS`.
- `params.required_tests` / `params.skipped_tests` flow into `CREATE_TESTS`/`CREATE_SUITE` via `ext.args` in `conf/modules.config`, not via logic inside these module files. Add new CLI flags the same way.
