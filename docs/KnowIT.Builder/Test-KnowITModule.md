---
document type: cmdlet
external help file: KnowIT.Builder-Help.xml
HelpUri: ''
Locale: en-US
Module Name: KnowIT.Builder
ms.date: 12/16/2026
PlatyPS schema version: 2024-05-01
title: Test-KnowITModule
---

# Test-KnowITModule

## SYNOPSIS

Runs the Pester tests of a KnowIT module project.

## SYNTAX

### Job

```
Test-KnowITModule [-ProjectFolder <string>] [-PesterConfiguration <hashtable>]
 [-OutputModulePath <string>] [-NoThrow] [-AsJob] [-JobVersion <version>]
 [-InitializationScript <scriptblock>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases: test


## DESCRIPTION

Runs Pester 5 or later with the given configuration; by default, on all the tests found in the project folder.
The tests run in the current session, or in a background job when AsJob is set.
A job can run on Windows PowerShell 5.1 to test modules that support it.

When tests fail, the command writes an error, unless NoThrow is set.
With NoThrow, it returns the Pester result object instead.

## EXAMPLES

### EXAMPLE 1

```powershell
test
```

Runs all the tests of the module project of the current folder in the current session.

### EXAMPLE 2

```powershell
Test-KnowITModule -OutputModulePath out/KnowIT.MyModule -AsJob -JobVersion 5.1
```

Imports the built module and runs the tests in a Windows PowerShell 5.1 job.

### EXAMPLE 3

```powershell
$result = Test-KnowITModule -PesterConfiguration @{ Run = @{ Path = 'tests/Public' } } -NoThrow
```

Runs the tests of the tests/Public folder and keeps the Pester result, even if some tests fail.

## PARAMETERS

### -AsJob

Runs the tests in a background job instead of the current session.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Job
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -InitializationScript

Script block that runs in the job before the tests, for example to import dependencies.
Use it with AsJob.

```yaml
Type: System.Management.Automation.ScriptBlock
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Job
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -JobVersion

PowerShell version of the job.
The only accepted value is 5.1, to run the tests on Windows PowerShell 5.1.
Use it with AsJob.

```yaml
Type: System.Version
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Job
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -NoThrow

Returns the Pester result object instead of writing an error when tests fail.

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

### -OutputModulePath

Path of a built module to import before running the tests, for example out/KnowIT.MyModule.
Use it to test the build output instead of the source files.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases:
- ImportModule
- ModulePath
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

### -PesterConfiguration

Pester configuration as a hashtable, with the structure that New-PesterConfiguration -Hashtable accepts.
Run.Path defaults to the project folder and Run.PassThru is always set.

```yaml
Type: System.Collections.Hashtable
DefaultValue: '@{}'
SupportsWildcards: false
Aliases:
- Configuration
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

- [Build-KnowITModule](Build-KnowITModule.md)
