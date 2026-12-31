---
document type: cmdlet
external help file: KnowIT.Builder-Help.xml
HelpUri: ''
Locale: en-US
Module Name: KnowIT.Builder
ms.date: 12/31/2026
PlatyPS schema version: 2024-05-01
title: New-KnowITModule
---

# New-KnowITModule

## SYNOPSIS

Creates a new KnowIT module project.

## SYNTAX

### __AllParameterSets

```
New-KnowITModule [-Name] <string> [[-Path] <string>] [-SkipGitInit]
```

## ALIASES

This cmdlet has no aliases.


## DESCRIPTION

Creates the folder `<Path>/<Name>` from the KnowIT.Builder template: module.psd1 with the module name and a new GUID, `src/<Name>.psm1`, the public and private source folders with the shared helpers, the run.ps1 and dev-build.ps1 scripts, .gitignore, .gitattributes and the guidelines for coding agents.

When git is available, it initializes a repository in the new folder and stages the files, unless `-SkipGitInit` is used.
Fails if the folder already exists.

## EXAMPLES

### EXAMPLE 1

```powershell
New-KnowITModule -Name KnowIT.MyModule -Path C:\repos
```

Creates the module project C:\repos\KnowIT.MyModule.

## PARAMETERS

### -Name

Name of the new module, for example KnowIT.MyModule.
It names the folder, the .psm1 file and the ModuleName key of module.psd1.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Path

Folder where the module project folder is created.
Defaults to the current folder.

```yaml
Type: System.String
DefaultValue: $PWD.Path
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -SkipGitInit

Does not initialize a Git repository in the new folder.
Use it when the folder is inside an existing repository.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS

- [New-KnowITModuleFunction](New-KnowITModuleFunction.md)
- [Build-KnowITModule](Build-KnowITModule.md)
