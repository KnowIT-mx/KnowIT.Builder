# CLAUDE.md

The general Claude Code notes for KnowIT modules (which import the general guide, `src/template/AGENTS.md`) come first, then the guide of this repository:

@src/template/CLAUDE.md
@AGENTS.md

The files in `src/template/` are written for generated modules. Here the module is KnowIT.Builder, so `<ModuleName>` means `KnowIT.Builder`. Where they differ, the root AGENTS.md wins.

## Verifying a change

On top of the general steps (build, check in a clean process):

- Help: `pwsh -NoProfile -Command "Import-Module ./out/KnowIT.Builder; Get-Help Build-KnowITModule -Full"`. A broken help file makes this command fail.
- Template or build changes: run the end-to-end check in the scratchpad. `New-KnowITModule` always runs `git init` in the folder it creates.

  ```powershell
  ./run.ps1; $env:TERM_PROGRAM = $null
  New-KnowITModule -Name KnowIT.Smoke -Path '<scratchpad>'
  Push-Location '<scratchpad>/KnowIT.Smoke'
  New-KnowITModuleFunction -Name Get-KnowITSmoke; Build-KnowITModule 6>&1
  Pop-Location
  ```

- Changes to `KnowIT.ModuleHelpers.ps1`: edit only `src/private/`. Before every commit that touches it, even one made by the user, run `./dev-build.ps1`, which copies it to `src/template/src/private/` and runs the tests, or check that `git diff --no-index src/private/KnowIT.ModuleHelpers.ps1 src/template/src/private/KnowIT.ModuleHelpers.ps1` prints nothing. Both files go in the commit. Also run the code that ships in generated modules on Windows PowerShell 5.1 (`powershell.exe -NoProfile ...`), which is available on this machine.
- Tests: `./dev-build.ps1 6>&1` runs them on PowerShell 7 and 5.1 before building. On this machine Windows PowerShell only finds Pester 3.4, so `Test-KnowITModule -AsJob -JobVersion 5.1` alone fails: use `dev-build.ps1`, or pass the same `-InitializationScript` it builds.

## Commits and pushes

- The trunk is `dev`: commit and `git push origin dev` following the global rule. The pipeline does not run on `dev`.
- A merge into `master` publishes a new version to the PowerShell Gallery. Do not push to `master`, and do not open or complete a pull request into it unless the user asks.
- Never push to the `github` remote; the pipeline mirrors it.
- Commit messages: English, imperative, short subject (`Add ...`, `Fix ...`, `Update ...`), as in the existing history.

## Status

As of 2026-12-29: version line `0.10.x-prerelease`, 8 public commands. All of them have markdown help in `docs/KnowIT.Builder/`, generated with `Update-KnowITModuleDocs`, and the build turns it into `KnowIT.Builder-Help.xml`. The error pattern (`Update-CallerPreference` + `$PSCmdlet.WriteCallerError($_)`) behaves like a compiled cmdlet; Pester tests cover it on PowerShell 7 and 5.1 (`tests/`), and `Update-KnowITModuleTemplate` on PowerShell 7. The other commands have no tests yet.

Pending:

- Pull request validation: create a pipeline from `pr-validation.yml` in Azure DevOps and add it as the build validation policy of `master` (Branch policies > Build validation). Until then, pull requests are not validated.
- Pushes to `dev` are not built (no CI trigger on `dev`).
