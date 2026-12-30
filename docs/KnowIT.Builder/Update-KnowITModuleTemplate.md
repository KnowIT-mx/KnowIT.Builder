---
document type: cmdlet
external help file: KnowIT.Builder-Help.xml
HelpUri: ''
Locale: en-US
Module Name: KnowIT.Builder
ms.date: 12/21/2026
PlatyPS schema version: 2024-05-01
title: Update-KnowITModuleTemplate
---

# Update-KnowITModuleTemplate

## SYNOPSIS

Updates the files of a KnowIT module project that come from the KnowIT.Builder template.

## SYNTAX

### __AllParameterSets

```
Update-KnowITModuleTemplate [[-ProjectFolder] <string>] [-Force] [-WhatIf] [-Confirm]
```

## ALIASES

This cmdlet has no aliases.

## DESCRIPTION

Brings the files that `New-KnowITModule` copied into a module project up to date with the template of the KnowIT.Builder version that runs the command.
Use it after updating KnowIT.Builder, so the module gets the new guidelines, helpers and build scripts.

Each file is applied according to who owns it:

- `src/private/KnowIT.ModuleHelpers.ps1` and `CLAUDE.md` come from KnowIT.Builder and are overwritten.
- `AGENTS.md` is updated up to the `## This module` heading; the module's own section, from that heading to the end, is kept.
- `.gitignore` gets the lines of the template it lacks, appended at the end.
- `run.ps1`, `dev-build.ps1`, `.gitattributes` and `_function.template` (in the public source folder) may have been adapted by the module.
- `module.psd1` and `src/<ModuleName>.psm1` belong to the module and are never changed.

Missing files are created.
A file that differs from the template and can't be updated safely (one the module may have adapted, or an `AGENTS.md` without the `## This module` heading) is kept, and the template version is saved next to it as `<file>.updated`, with a warning: merge it by hand and delete it.
With `-Force`, those files are overwritten instead.
Files are compared ignoring line endings, and written with LF line endings and the encoding of the template (UTF-8, with a BOM in PowerShell files).

In a Git repository, the working tree must have no uncommitted changes, so every update can be reviewed in the diff and undone; otherwise the command fails, also with `-Force`.
Use `-WhatIf` to see which files would change, which works with uncommitted changes too.

When the project is not in a Git repository (or Git is not installed), existing files are never changed: the command only adds new files, the missing ones and a `<file>.updated` for each file that changed, ignores `-Force`, and warns you to initialize a Git repository.

## EXAMPLES

### EXAMPLE 1

```powershell
Update-KnowITModuleTemplate -WhatIf
```

Shows which files of the module project of the current folder would be created or updated, without changing them.

### EXAMPLE 2

```powershell
Update-KnowITModuleTemplate
git diff
```

Updates the files that changed in the template, then shows the changes for review. Look for `*.updated` files to merge by hand.

### EXAMPLE 3

```powershell
Update-KnowITModuleTemplate -Path ./KnowIT.Smoke -Force
```

Updates the module project in ./KnowIT.Smoke, also overwriting the files the module may have adapted, such as run.ps1 and dev-build.ps1.

## PARAMETERS

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- cf
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Force

Overwrites the files that can't be updated safely (run.ps1, dev-build.ps1, .gitattributes, _function.template, or AGENTS.md without the '## This module' heading) instead of saving the template version as `<file>.updated`.
It does not skip the check for a clean Git working tree, and it is ignored when the project is not in a Git repository.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ProjectFolder

Folder of the module project, the one that contains module.psd1.
Defaults to the nearest folder with a module.psd1 file, starting from the current folder and going up.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases:
- Path
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -WhatIf

Runs the command in a mode that only reports what would happen without performing the actions.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- wi
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

### KnowIT.Builder.TemplateFile

One object for each file written, with its Path (relative to the project folder) and Action: Created, Updated, or Proposed for a `<file>.updated` file.
Up-to-date files are only reported with -Verbose.

## NOTES

## RELATED LINKS

- [New-KnowITModule](New-KnowITModule.md)
- [Build-KnowITModule](Build-KnowITModule.md)

