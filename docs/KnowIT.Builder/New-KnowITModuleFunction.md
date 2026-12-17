---
document type: cmdlet
external help file: KnowIT.Builder-Help.xml
HelpUri: ''
Locale: en-US
Module Name: KnowIT.Builder
ms.date: 12/16/2026
PlatyPS schema version: 2024-05-01
title: New-KnowITModuleFunction
---

# New-KnowITModuleFunction

## SYNOPSIS

Creates the source file of a new public function in a KnowIT module project.

## SYNTAX

### __AllParameterSets

```
New-KnowITModuleFunction [-Name] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases: nfunc


## DESCRIPTION

Creates `<Name>.ps1` in the public source folder of the module project of the current folder.
The file is made from the _function.template file of that folder, or from the KnowIT.Builder default template when the project has none, replacing the {{FunctionName}} placeholder with the function name.

When run from the Visual Studio Code terminal, the new file is opened in the editor.
Fails if the file already exists.

## EXAMPLES

### EXAMPLE 1

```powershell
nfunc Get-KnowITData
```

Creates src/public/Get-KnowITData.ps1 in the module project of the current folder.

## PARAMETERS

### -Name

Name of the new function, for example Get-KnowITData.
It is also the name of the file.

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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS

- [New-KnowITModule](New-KnowITModule.md)
- [Build-KnowITModule](Build-KnowITModule.md)
