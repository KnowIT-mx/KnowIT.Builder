# CLAUDE.md

The project guidelines are in AGENTS.md, imported here. This file adds only what is specific to Claude Code.

@AGENTS.md

## Running PowerShell

- Use the PowerShell tool (pwsh 7) for anything that loads the module or KnowIT.Builder.
- Each tool call starts a new session: run `./run.ps1` in the **same call** as the command you want to try, for example `./run.ps1; Get-KnowITData -Name x`.
- KnowIT.Builder writes its progress with `Write-Host` (information stream). Add `6>&1` to capture it.
- `New-KnowITModuleFunction` opens the new file in VS Code when `$env:TERM_PROGRAM` is `vscode`. Set `$env:TERM_PROGRAM = $null` in the same call to avoid opening files in the user's editor.

## Verifying a change

1. Build: `./dev-build.ps1 6>&1`.
2. Check the build in a clean process, for example the exported commands:

   ```powershell
   pwsh -NoProfile -Command "Import-Module ./out/<ModuleName> -PassThru | Select-Object -ExpandProperty ExportedCommands"
   ```

3. Run the tests with `Test-KnowITModule`, on the built module (`-OutputModulePath out/<ModuleName>`) and, if the module supports Windows PowerShell 5.1, also with `-AsJob -JobVersion 5.1`.

## Files

- The Write tool saves UTF-8 **without** BOM. After creating a `.ps1`, `.psm1`, `.psd1` or `.template` file, add the BOM:

  ```powershell
  $file = 'src/private/NewFile.ps1'
  [IO.File]::WriteAllText($file, [IO.File]::ReadAllText($file), [Text.UTF8Encoding]::new($true))
  ```

  New public functions are always created with `New-KnowITModuleFunction -Name Verb-Noun` (see AGENTS.md), which already writes the BOM. Run it with the PowerShell tool from the project root, after `./run.ps1` or with KnowIT.Builder imported.
- Do not edit `out/`, and do not read `.env` (local, may hold secrets).
