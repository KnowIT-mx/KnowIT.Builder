---
document type: cmdlet
external help file: KnowIT.Builder-Help.xml
HelpUri: ''
Locale: en-US
Module Name: KnowIT.Builder
ms.date: 12/16/2026
PlatyPS schema version: 2024-05-01
title: Build-KnowITModule
---

# Build-KnowITModule

## SYNOPSIS

Builds a KnowIT module project into a single script module with its manifest.

## SYNTAX

### BuildNumber (Default)

```
Build-KnowITModule [[-ProjectFolder] <string>] [-BuildNumber <int>] [-OutputPath <string>]
 [-ExtraContent <string[]>] [-Manifest <hashtable>] [<CommonParameters>]
```

### Version

```
Build-KnowITModule [[-ProjectFolder] <string>] [-Version <string>] [-OutputPath <string>]
 [-ExtraContent <string[]>] [-Manifest <hashtable>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases: build


## DESCRIPTION

Reads the module.psd1 file of the project and merges the source files of the folders listed in PSSourceFiles, followed by the module's own .psm1 file, into one `<ModuleName>.psm1`.
Then it copies the ExtraContent files and writes the module manifest with the public functions and their aliases.

When `docs/<ModuleName>` contains markdown help (created with Update-KnowITModuleDocs), it also builds `<ModuleName>-Help.xml` and replaces the comment-based help of the documented commands with a reference to that file, so Get-Help shows the markdown content.

The output goes to `out/<ModuleName>` in the project folder, unless OutputPath or the OutputFolder key of module.psd1 says otherwise.
The version comes from module.psd1: a final 'x' segment is replaced by BuildNumber, or by the current Unix time in minutes when no build number is given.

## EXAMPLES

### EXAMPLE 1

```powershell
build
```

Builds the module project of the current folder.
If the version in module.psd1 ends in 'x', the build number is the current Unix time in minutes.

### EXAMPLE 2

```powershell
Build-KnowITModule -Path C:\repos\KnowIT.MyModule -BuildNumber 42
```

Builds the module project in C:\repos\KnowIT.MyModule.
A version 1.0.x-beta in module.psd1 becomes 1.0.42-beta.

### EXAMPLE 3

```powershell
Build-KnowITModule -Version 2.0.0 -OutputPath ./artifacts
```

Builds version 2.0.0 into the artifacts folder, ignoring the version of module.psd1.

## PARAMETERS

### -BuildNumber

Number that replaces the build segment of the version in module.psd1 (the 'x' segment, or the last segment of a fixed version).
When omitted, an 'x' segment gets the current Unix time in minutes and a fixed version is used as is.

```yaml
Type: System.Int32
DefaultValue: -1
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: BuildNumber
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ExtraContent

Files or folders to copy to the output folder, relative to the src folder of the project (or to the project folder when there is no src folder).
Replaces the ExtraContent key of module.psd1.

```yaml
Type: System.String[]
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

### -Manifest

Manifest values that are added to the Manifest key of module.psd1, or replace its values.
Keys must be parameters of New-ModuleManifest.
The keys of PrivateData are merged with the existing ones.

```yaml
Type: System.Collections.Hashtable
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

### -OutputPath

Folder where the module folder is created, as `<OutputPath>/<ModuleName>`.
Overrides the OutputFolder key of module.psd1.
A relative path is resolved from the current folder.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases:
- OutputFolder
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

### -Version

Version to build instead of the Version key of module.psd1.
Format: Major[.Minor].Build with an optional alphanumeric prerelease label, for example 1.2.3 or 1.2.x-beta.
Cannot be used with BuildNumber.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Version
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

- [New-KnowITModule](New-KnowITModule.md)
- [Test-KnowITModule](Test-KnowITModule.md)
- [Update-KnowITModuleDocs](Update-KnowITModuleDocs.md)
- [Get-KnowITModuleInfo](Get-KnowITModuleInfo.md)
