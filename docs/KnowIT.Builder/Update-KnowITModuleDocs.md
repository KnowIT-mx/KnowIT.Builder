---
document type: cmdlet
external help file: KnowIT.Builder-Help.xml
HelpUri: ''
Locale: en-US
Module Name: KnowIT.Builder
ms.date: 12/16/2026
PlatyPS schema version: 2024-05-01
title: Update-KnowITModuleDocs
---

# Update-KnowITModuleDocs

## SYNOPSIS

Creates or updates the markdown help of a KnowIT module.

## SYNTAX

### __AllParameterSets

```
Update-KnowITModuleDocs [[-ProjectFolder] <string>] [[-OutputModulePath] <string>]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases: docs


## DESCRIPTION

Imports the built module in a separate session and uses PlatyPS to keep the markdown help in `docs/<ModuleName>` up to date: it updates the syntax and parameters of each documented command, creates a file for each command that has none (based on its comment-based help) and regenerates the module page, `<ModuleName>.md`.
Files with 'status: obsolete' in their header are not updated.

The help is generated from the build output, so build the module first.
Once a command has its markdown file, that file is the source of its help: edit the markdown, not the comment-based help.

## EXAMPLES

### EXAMPLE 1

```powershell
build; docs
```

Builds the module project of the current folder and updates its markdown help.

### EXAMPLE 2

```powershell
Update-KnowITModuleDocs -OutputModulePath ./artifacts/KnowIT.MyModule
```

Updates the markdown help from the module built in the artifacts folder.

## PARAMETERS

### -OutputModulePath

Path of the built module to document.
The last folder must have the name of the module.
Defaults to the module folder in the build output, `out/<ModuleName>`.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases:
- ModulePath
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

### -ProjectFolder

Folder of the module project, the one that contains module.psd1.
Defaults to the nearest folder with a module.psd1 file, starting from the current folder and going up.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS

- [Build-KnowITModule](Build-KnowITModule.md)
