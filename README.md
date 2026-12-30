# KnowIT.Builder

KnowIT.Builder creates, builds, tests and documents PowerShell modules with a common structure. You write one function per file. KnowIT.Builder turns the sources into a single `.psm1` file, generates the manifest and the help file, and leaves the module ready to publish.

It works the same whether you write the code yourself or with a coding agent (Claude Code, GitHub Copilot, Codex, Cursor...): every new project includes guidelines for agents that describe its conventions.

> 🚧 KnowIT.Builder is a prerelease (`0.10.x`). Commands and conventions may still change.

## 📦 Requirements

- PowerShell 7.4 or later to develop and build. The modules you build can target Windows PowerShell 5.1 (see [PowerShell versions](#-powershell-versions)).
- [Pester](https://pester.dev) 5 or later, to run tests.
- [Microsoft.PowerShell.PlatyPS](https://www.powershellgallery.com/packages/Microsoft.PowerShell.PlatyPS) 1.0.3 or later, for the help files.
- Git (optional): new projects start as a Git repository.

## 🚀 Installation

```powershell
Install-PSResource KnowIT.Builder -Prerelease
Install-PSResource Pester, Microsoft.PowerShell.PlatyPS
```

With PowerShellGet 2, use `Install-Module KnowIT.Builder -AllowPrerelease` instead.

## ⚡ Quick start

```powershell
New-KnowITModule -Name KnowIT.Inventory -Path C:\repos
cd C:\repos\KnowIT.Inventory

nfunc Get-KnowITServer       # creates src/public/Get-KnowITServer.ps1
# ... write the function ...

./run.ps1                    # loads the module from src/ to try it
Get-KnowITServer

./dev-build.ps1              # builds out/KnowIT.Inventory
docs                         # creates the markdown help in docs/KnowIT.Inventory
test                         # runs the Pester tests
```

## 🗂️ The project

`New-KnowITModule` creates this structure:

```text
KnowIT.Inventory/
├── module.psd1               # Project data: name, version, source folders, manifest values
├── run.ps1                   # Imports the module from src/ into the current session
├── dev-build.ps1             # Development build to out/KnowIT.Inventory
├── AGENTS.md, CLAUDE.md      # Guidelines for coding agents
├── .gitignore, .gitattributes
└── src/
    ├── KnowIT.Inventory.psm1 # Module root: initialization code
    ├── public/               # Exported functions, one per file
    │   └── _function.template
    └── private/              # Internal helpers
        └── KnowIT.ModuleHelpers.ps1
```

You add `tests/` for the Pester tests and, after the first build, `docs/` holds the help. The build output goes to `out/`, which Git ignores.

`module.psd1` is not the module manifest: it holds the data that KnowIT.Builder needs, and the build generates the manifest from it.

```powershell
@{
    ModuleName    = 'KnowIT.Inventory'
    ModuleId      = '<GUID created by New-KnowITModule>'
    Description   = 'Server inventory commands'
    Author        = 'KnowIT'
    Version       = '1.0.x-beta'

    PSSourceFiles = 'public', 'private'    # the folder named public is exported
    ExtraContent  = '*.ps1xml'             # files copied as is to the output
    ExternalModules = 'Az.Accounts'        # RequiredModules of the manifest

    Manifest = @{                          # any parameter of New-ModuleManifest
        PowerShellVersion = 7.4
        Tags              = 'Inventory'
    }
}
```

The `x` of the version is replaced on each build: by the build number (`build -BuildNumber 42` gives `1.0.42-beta`) or, without one, by the Unix time in minutes. The full list of keys is in the guidelines that come with each project (`AGENTS.md`).

## 🛠️ Commands

| Command | Alias | What it does |
| --- | --- | --- |
| [New-KnowITModule](docs/KnowIT.Builder/New-KnowITModule.md) | | Creates a module project and initializes its Git repository |
| [New-KnowITModuleFunction](docs/KnowIT.Builder/New-KnowITModuleFunction.md) | `nfunc` | Creates a public function from the project's template |
| [Build-KnowITModule](docs/KnowIT.Builder/Build-KnowITModule.md) | `build` | Builds the module: `.psm1`, manifest and help file |
| [Test-KnowITModule](docs/KnowIT.Builder/Test-KnowITModule.md) | `test` | Runs the Pester tests, in the session or in a job (also on Windows PowerShell 5.1) |
| [Update-KnowITModuleDocs](docs/KnowIT.Builder/Update-KnowITModuleDocs.md) | `docs` | Creates or updates the markdown help from the built module |
| [Get-KnowITModuleInfo](docs/KnowIT.Builder/Get-KnowITModuleInfo.md) | `moduleinfo` | Returns the processed data of `module.psd1` |
| [Update-KnowITModuleTemplate](docs/KnowIT.Builder/Update-KnowITModuleTemplate.md) | | Updates the project files that come from the KnowIT.Builder template |
| [Write-KnowITBuild](docs/KnowIT.Builder/Write-KnowITBuild.md) | `Out-Build` | Writes `[BUILD]` progress messages, for build scripts |

`Get-Help <Command> -Full` shows the full help of each command.

## 🔄 Working on a module

### Write functions

Create every public function with `nfunc Verb-Noun`. The file comes from `src/public/_function.template`, which you can adapt to the project, with the help block, `[CmdletBinding()]` and the error pattern ready:

```powershell
function Get-KnowITServer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name
    )

    try {
        Update-CallerPreference $PSCmdlet

        # ...
    }
    catch {
        $PSCmdlet.WriteCallerError($_)
    }
}
```

With this pattern, the function behaves like a compiled cmdlet:

- It honors the caller's `$VerbosePreference`, `$WhatIfPreference` and the other preference variables.
- The first failed statement ends the function.
- The caller gets a single error, from the function: non-terminating by default, terminating with `-ErrorAction Stop` or `$ErrorActionPreference = 'Stop'`.

Put internal helpers in `src/private/`. Run `./run.ps1` after each change to reload the module from the sources.

### Build

`build` (or `./dev-build.ps1`) merges the source files into `out/<ModuleName>/<ModuleName>.psm1` and writes the manifest. The exported functions and aliases come from the code: in each file of `public/`, the first function and the aliases of its `[Alias()]` attribute. You do not maintain lists of exports.

A few lines of the sources have a special meaning for the build. Code between `#region SKIP_BUILD` and `#endregion` is left out. Lines that start with `using` are moved to the top of the built file. The details are in the project's `AGENTS.md`.

### Document

1. Write comment-based help in the function, with at least `.SYNOPSIS` and `.DESCRIPTION`.
2. Build and run `docs`. It creates `docs/<ModuleName>/<Command>.md` for each command.
3. From then on, edit the markdown. After changing parameters, build and run `docs` again: it updates the syntax and keeps your text.

The build turns the markdown into `<ModuleName>-Help.xml`, which `Get-Help` uses.

### Test

Write Pester tests in `tests/`, for example `tests/Public/Get-KnowITServer.Tests.ps1`, and run them:

```powershell
test                                                 # in the current session
test -OutputModulePath out/KnowIT.Inventory          # importing the built module first
test -OutputModulePath out/KnowIT.Inventory -AsJob -JobVersion 5.1   # on Windows PowerShell 5.1
```

Without `-OutputModulePath`, the tests load the module themselves, for example by importing `src/<ModuleName>.psm1` in `BeforeAll`. When tests fail, `test` writes an error, so a build script with `$ErrorActionPreference = 'Stop'` stops.

### Publish

Build with the final version and publish the output folder:

```powershell
build -BuildNumber 42
Publish-PSResource -Path out/KnowIT.Inventory -Repository PSGallery -ApiKey $apiKey
```

## 💻 PowerShell versions

The build always runs on PowerShell 7.4 or later, but the module runs on the version set in `Manifest.PowerShellVersion` (7.4 in new projects). To support Windows PowerShell 5.1:

- set `PowerShellVersion = '5.1'`;
- keep all the code compatible with 5.1 (no `??`, `?:`, `&&`, `ForEach-Object -Parallel`...);
- run the tests on 5.1 with `test -AsJob -JobVersion 5.1`.

The files that come from the template are already compatible with 5.1.

## 🤖 Working with coding agents

Each project includes guidelines for agents:

- **`AGENTS.md`** describes the conventions: structure, how the build treats the sources, code style, the error pattern, versions, documentation and tests. Copilot, Codex, Cursor and most other agents read it.
- **`CLAUDE.md`** imports `AGENTS.md` and adds notes for Claude Code: how to run PowerShell commands, how to check a change, and the file encoding.

To get the most out of them:

1. Fill in the **This module** section at the end of `AGENTS.md`: what the module is for, its dependencies, the services it uses and how it is released. Notes that apply only to your module go there.
2. Ask for whole tasks in your own words. The guidelines already tell the agent how to do them. For example:
   - *"Add a `Get-KnowITServer` command that reads the servers from the inventory API, with tests."*
   - *"Build, update the help and run the tests on PowerShell 7 and 5.1."*
3. Review the result as you would review a colleague's code. The agent builds the module and runs the tests, but you decide what goes into the repository.

The agent uses the same commands that you do, so you can mix manual work and agent work in the same project.

## 🔁 Updating a project

`New-KnowITModule` copies the template once, and later KnowIT.Builder versions do not change existing projects on their own. After updating KnowIT.Builder, run this from the project, with every change committed (the command requires a clean Git working tree):

```powershell
Update-KnowITModuleTemplate -WhatIf   # see which files would change
Update-KnowITModuleTemplate           # update them, then review with git diff
```

It creates the missing files, overwrites the files that come from KnowIT.Builder (`src/private/KnowIT.ModuleHelpers.ps1`, `CLAUDE.md`), updates `AGENTS.md` keeping its `## This module` section and adds the missing lines to `.gitignore`. When a file you may have adapted (`run.ps1`, `dev-build.ps1`, `.gitattributes`, `_function.template`) differs, it keeps it and saves the template version as `<file>.updated`, for you to merge by hand; `-Force` overwrites it instead. `module.psd1` and the module's `.psm1` are never changed. Outside a Git repository it only adds new files (the missing ones and the `.updated` versions) and ignores `-Force`.

Some changes also require updating existing functions. For example, the error pattern moved from `$PSCmdlet.WriteError($_)` to `$PSCmdlet.WriteCallerError($_)` in the `catch` blocks, which needs the new `KnowIT.ModuleHelpers.ps1`.

## 🤝 Contributing

KnowIT.Builder is built with its own commands. The guidelines for working on this repository, for people and agents, are in [AGENTS.md](AGENTS.md).

## 🙌 Acknowledgments

This project was inspired by the ideas and concepts of [ModuleTools](https://github.com/belibug/ModuleTools). We acknowledge the original work and the foundation it provided for KnowIT.Builder.

## 📃 License

[MIT](LICENSE) © 2026 KnowIT Soluciones

## 👤 Author

José Ramón Aguilar

## 🌐 Languages

- [Español (LEEME.md)](LEEME.md)
- English (README.md)
