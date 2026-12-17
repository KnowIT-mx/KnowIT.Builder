---
document type: cmdlet
external help file: KnowIT.Builder-Help.xml
HelpUri: ''
Locale: en-US
Module Name: KnowIT.Builder
ms.date: 12/16/2026
PlatyPS schema version: 2024-05-01
title: Get-KnowITModuleInfo
---

# Get-KnowITModuleInfo

## SYNOPSIS

Gets the data of a KnowIT module project.

## SYNTAX

### __AllParameterSets

```
Get-KnowITModuleInfo [[-ProjectFolder] <string>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases: moduleinfo


## DESCRIPTION

Reads the module.psd1 file of the project, checks that it has the required keys and returns its values together with the values that KnowIT.Builder computes from them: ProjectFolder, OutputFolder, DocsFolder, PSPublicSource and the defaults of Manifest and MergePSM.

The data is returned even when the version format is not valid; in that case an error is also written.

## EXAMPLES

### EXAMPLE 1

```powershell
moduleinfo
```

Returns the data of the module project of the current folder.

### EXAMPLE 2

```powershell
(Get-KnowITModuleInfo -Path C:\repos\KnowIT.MyModule).OutputFolder
```

Returns the folder where the module in C:\repos\KnowIT.MyModule is built.

## PARAMETERS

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
