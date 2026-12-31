# AGENTS.md - KnowIT.Builder

KnowIT.Builder is the PowerShell module that creates, builds, tests and documents KnowIT modules. It is a KnowIT module itself, and it is built with its own commands.

- **General conventions:** [src/template/AGENTS.md](src/template/AGENTS.md) covers the project layout, how the build treats source code, code style, the error pattern, PowerShell versions, documentation and testing. `New-KnowITModule` copies that file into every new module, and it applies to this repository too.
- **This file:** what is specific to KnowIT.Builder, and where it departs from the general guide.

Tool-specific notes live in separate files, such as [CLAUDE.md](CLAUDE.md).

## Commands of the module

| Command | Alias | Purpose |
| --- | --- | --- |
| `New-KnowITModule` | | Creates a module project from `src/template/` and runs `git init` (unless `-SkipGitInit`) |
| `New-KnowITModuleFunction` | `nfunc` | Creates a public function file from `_function.template` |
| `Build-KnowITModule` | `build` | Compiles `src/` into a single `.psm1`, the manifest and the help file |
| `Test-KnowITModule` | `test` | Runs Pester 5+ tests, in the current session or in a job (optionally Windows PowerShell 5.1) |
| `Update-KnowITModuleDocs` | `docs` | Creates or updates the PlatyPS markdown help from the built module |
| `Get-KnowITModuleInfo` | `moduleinfo` | Returns the processed `module.psd1` data |
| `Update-KnowITModuleTemplate` | | Updates the files of a module project that come from `src/template/` (keeps the module's own parts) |
| `Write-KnowITBuild` | `Out-Build` | Writes `[BUILD]` progress messages |

The full help of each command is in [docs/KnowIT.Builder/](docs/KnowIT.Builder/).

## Requirements

- PowerShell 7.4+ (`PowerShellVersion = 7.4` in `module.psd1`). The builder's code uses PowerShell 7 syntax (`?:`, `??=`, continuation lines that start with `|`, `[ValidateNotNullOrWhiteSpace()]`).
- **Exception:** code that ends up in generated modules must stay compatible with Windows PowerShell 5.1, because those modules may target it. That is everything under `src/template/`, plus `src/private/KnowIT.ModuleHelpers.ps1`.
- Pester 5+ for `Test-KnowITModule`; `Microsoft.PowerShell.PlatyPS` 1.0.3+ for `Update-KnowITModuleDocs` and to build the help file.
- CI builds on Linux (`ubuntu-latest`): the code must be cross-platform.

## Repository layout

```text
module.psd1                  # Project data of KnowIT.Builder
build.ps1                    # CI build: ./run.ps1 + Test-KnowITModule + Build-KnowITModule @PSBoundParameters
dev-build.ps1                # Local build: tests (also on Windows PowerShell 5.1 on Windows), then version '1.0.x-development'
run.ps1                      # Imports src/KnowIT.Builder.psm1 into the current session
azure-pipelines.yml          # Build, publish to the PowerShell Gallery, mirror to GitHub
pr-validation.yml             # Pull request validation: build and tests on Linux and Windows
docs/KnowIT.Builder/         # Markdown help of the commands (source of truth)
src/
  KnowIT.Builder.psm1        # Module root
  public/                    # One exported function per file, plus _function.template
  private/
    BuildPSM.ps1             # BuildPSM, ParseSource, SetExternalHelp
    HelpFile.ps1             # ImportCommandHelp, BuildHelpFile
    Manifest.ps1             # BuildManifest
    ModuleData.ps1           # GetModuleFileData, FindProjectRoot, ReplaceModuleData
    Sources.ps1              # ProcessSourceFolders, FindCurrentPSM
    Version.ps1              # ValidateVersion, GetBuildVersion
    Template.ps1             # GetTemplateFiles, MergeTemplateText
    ExternalModules.ps1      # AssertPesterModule, AssertPlatyPSModule
    Common.ps1               # NewBuildDirectory, ReadTextFile, IsGitRepository, AssertCleanGitTree
    KnowIT.ModuleHelpers.ps1 # Shared helpers; the build scripts copy it to src/template/src/private/
  template/                  # Copied by New-KnowITModule; shipped in the package as ExtraContent
    AGENTS.md, CLAUDE.md     # Guidelines for generated modules (the general guide)
    module.psd1, run.ps1, dev-build.ps1, dot.gitignore, dot.gitattributes
    src/Module.psm1          # Renamed to <ModuleName>.psm1
    src/public/_function.template
    src/private/KnowIT.ModuleHelpers.ps1
tests/                       # Pester tests
out/KnowIT.Builder/          # Build output (gitignored)
```

`sandbox.ps1`, `.env` and `env.ps1` are local, gitignored files: do not commit them or depend on them.

## Commands

```powershell
./run.ps1                    # load the module from src/ (re-run after every change)
./dev-build.ps1              # run the tests (7 and, on Windows, 5.1), then build to out/KnowIT.Builder, version 1.0.<minutes>-development
./build.ps1 -BuildNumber 5   # run the tests, then build like CI: version from module.psd1, 'x' replaced by 5
./build.ps1 -Version 1.2.3   # build an explicit version
./build.ps1 -OutputPath dir  # build to dir/KnowIT.Builder
```

`-Version` and `-BuildNumber` are mutually exclusive. Run everything from the repository root. There is no linter. The Pester tests are in `tests/` (see [Testing](#testing)).

## Where this repository departs from the general guide

- **Module root.** `src/KnowIT.Builder.psm1` reads `module.psd1` with `Import-PowerShellDataFile` instead of calling `Get-KnowITModuleInfo`: the builder cannot depend on an installed copy of itself.
- **Module files.** Functions find `template/` through `$script:PSModuleRoot`, set in the `.psm1`.
- **Progress messages.** Use `Write-Build '<message>' [<color>]`, an internal alias of `Write-KnowITBuild` that the `.psm1` defines and does not export. `Write-Build` with no arguments writes a separator line. `Write-Host` appears only inside `Write-KnowITBuild`.
- **Naming.** Public functions are `Verb-KnowITNoun`. Reuse the standard parameters: `-ProjectFolder` (alias `Path`, defaults to the nearest folder with a `module.psd1`), `-OutputPath` (alias `OutputFolder`) and `-OutputModulePath` (alias `ModulePath`).
- **Build state.** Private helpers receive the `$ModuleData` hashtable that `GetModuleFileData` creates, and read or extend it. Build state never goes in script variables.
- **Help in code.** Once a command has its markdown file, the code keeps only `.SYNOPSIS`; the rest of its help is in `docs/KnowIT.Builder/`. A new command needs `.SYNOPSIS` and `.DESCRIPTION` until its markdown is generated.

## How Build-KnowITModule works

1. `GetModuleFileData` reads `module.psd1` into `$ModuleData`; parameter overrides are applied; the location moves to `src/`.
2. `ProcessSourceFolders` lists the public and private files, takes the exported functions and aliases from the code, and sets `BuildHelp` when `docs/<ModuleName>` has markdown files.
3. `ImportCommandHelp` reads the markdown with PlatyPS into `$ModuleData.CommandHelp`. If it fails, the build warns and goes on without help.
4. `BuildPSM` merges the files through `ParseSource` (`using`, `#requires`, `SKIP_BUILD`), merges the `.psm1`, and calls `SetExternalHelp` for the documented commands.
5. `ExtraContent` is copied.
6. `BuildHelpFile` writes `<ModuleName>-Help.xml`, without the relative related links.
7. `BuildManifest` calls `New-ModuleManifest` with the computed values; `GetBuildVersion` sets the final version.

When changing the build:

- If the change affects how module sources must be written, update "How the build treats the source code" in [src/template/AGENTS.md](src/template/AGENTS.md) in the same change.
- `SetExternalHelp` works on PowerShell tokens on purpose. Do not go back to a regex over the merged source: the builder's own code contains help-like text inside strings, and a regex would rewrite it in the built module.
- `ParseSource` reads line by line, and any line that starts with `using` or `#requires -Modules` counts, even inside a here-string. This applies to the builder's own code as well.
- `ReplaceModuleData` fills the template's `module.psd1` by rewriting `Key = value` lines and replacing the text `KnowIT.Module`: keep one key per line there. Files named `dot.*` at the template root are renamed to `.*`.

## Template maintenance

- Edit only `src/private/KnowIT.ModuleHelpers.ps1`. `build.ps1` and `dev-build.ps1` copy it over `src/template/src/private/KnowIT.ModuleHelpers.ps1` before the tests, so a change made only in the template copy is lost. Before committing a change to it, run `./dev-build.ps1` (or `./build.ps1`) so the template copy is updated and the tests run, and commit both files together. If you commit without building, first check that the copies are identical: `git diff --no-index src/private/KnowIT.ModuleHelpers.ps1 src/template/src/private/KnowIT.ModuleHelpers.ps1` prints nothing.
- Keep the template files compatible with Windows PowerShell 5.1.
- `src/template/AGENTS.md` and `src/template/CLAUDE.md` are read inside generated modules. Write them in generic terms ("the module"), without references to files of this repository.
- After changing the template or the build, run the end-to-end check: create a module with `New-KnowITModule` in a temporary folder, add a function with `New-KnowITModuleFunction`, and build it.

## Documentation

- `docs/KnowIT.Builder/` is the source of truth for the help. After changing parameters, run `./dev-build.ps1`, then `./run.ps1; Update-KnowITModuleDocs`, and rebuild so the help file includes the change.
- `README.md` (English) and `LEEME.md` (Spanish) are kept in sync: update both when one changes.

## Testing

- `tests/Public/Update-KnowITModuleTemplate.Tests.ps1` creates module projects with `New-KnowITModule -SkipGitInit` in `$TestDrive`, initializes their Git repository itself (with the initial branch named, so git prints no hints), and runs the command on them, with Git (clean and with uncommitted changes) and without it. It uses the KnowIT.Builder already loaded in the session, or imports it from `src/`, and is skipped on Windows PowerShell, where the builder does not run.
- `tests/Private/Update-CallerPreference.Tests.ps1` covers `Update-CallerPreference` and the error pattern. They load `KnowIT.ModuleHelpers.ps1` into a dynamic module, so the test code is the caller in another session state, as with a real module, and they compare the results with those of a compiled cmdlet. They also check that the two copies of the file are identical, which matters when they run outside the build scripts (those copy the file first).
- `build.ps1`, and so the pipeline, runs them on PowerShell 7 before building and stops if one fails. `dev-build.ps1` also runs them on Windows PowerShell 5.1 when it runs on Windows, putting first in the job's `PSModulePath` the modules folder of the newest Pester 5+ that PowerShell 7 sees, because Windows PowerShell may only find Pester 3.4. Run them with `./run.ps1; Test-KnowITModule`, and on Windows PowerShell 5.1 with `Test-KnowITModule -AsJob -JobVersion 5.1`, because that code ships in generated modules.
- For everything else, verify changes by building and running the affected commands. For help changes, check `Get-Help <Command> -Full` on the built module in a new process. For template or build changes, also run the end-to-end check.
- New tests follow the general guide (`tests/`, Pester 5+, `$TestDrive`).

## Branches, CI and releases

- `dev` is the trunk: commit and push there. The pipeline does not run on `dev`.
- `master` is the release branch. Changes reach it through a pull request from `dev`. A push to `master` that touches `src/` or `module.psd1` runs [azure-pipelines.yml](azure-pipelines.yml): it builds with the pipeline's build number (`yyMMrrr`), **publishes to the PowerShell Gallery** and mirrors `master` and the tags to GitHub.
- Pull requests into `master` are validated by [pr-validation.yml](pr-validation.yml), a separate pipeline that the build validation policy of `master` runs (Azure Repos ignores the `pr` trigger of the YAML). It builds and runs the tests on Linux (`build.ps1`) and on Windows (`dev-build.ps1`, which adds Windows PowerShell 5.1), with the default build number of Azure DevOps and without the variable group, so pull requests never use the release build numbers or the secrets.
- In `azure-pipelines.yml`, `IsRelease` is true only on `master`: a manual run from another branch builds and tests, but does not publish or mirror.
- `origin` (Azure Repos) is the source of truth. `github` is a mirror that the pipeline force-pushes with `--prune`: never push to it directly.
- The release line is set by `Version` in `module.psd1` (currently `0.10.x-prerelease`). Change it only when asked.

## Known deviations

Current code that does not follow the guides. Fix it when you work on that area, and do not copy it:

- `ParseSource` writes to `$SourceBuilder` (a variable of `BuildPSM`, through dynamic scope) instead of its own `$Builder` parameter.
- `BuildPSM.ps1`, `Manifest.ps1` and `ModuleData.ps1` have no BOM.
- Several paths are built by interpolation instead of `Join-Path` (always with `/`, which is acceptable).
