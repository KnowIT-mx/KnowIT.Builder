---
document type: cmdlet
external help file: KnowIT.Builder-Help.xml
HelpUri: ''
Locale: en-US
Module Name: KnowIT.Builder
ms.date: 12/16/2026
PlatyPS schema version: 2024-05-01
title: Write-KnowITBuild
---

# Write-KnowITBuild

## SYNOPSIS

Writes a build progress message to the host.

## SYNTAX

### Message

```
Write-KnowITBuild [[-Message] <string>] [[-Color] <ConsoleColor>] [<CommonParameters>]
```

### BlankLine

```
Write-KnowITBuild -BlankLine [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases: Out-Build


## DESCRIPTION

Writes the message with the [BUILD] prefix in the given color.
It is meant for build scripts and for the KnowIT.Builder commands.
Messages go to the host (the information stream), not to the pipeline.

## EXAMPLES

### EXAMPLE 1

```powershell
Write-KnowITBuild 'Copying files...'
```

Writes "[BUILD] Copying files..." in blue.

### EXAMPLE 2

```powershell
'Step 1', 'Step 2' | Out-Build -Color Green
```

Writes one green message for each string in the pipeline.

## PARAMETERS

### -BlankLine

Writes an empty line instead of a message.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases:
- LineBreak
ParameterSets:
- Name: BlankLine
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Color

Console color of the message.
Defaults to Blue.

```yaml
Type: System.ConsoleColor
DefaultValue: Blue
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Message
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Message

Text of the message.
Accepts input from the pipeline.
Without a message, only the [BUILD] prefix is written.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Message
  Position: 0
  IsRequired: false
  ValueFromPipeline: true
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

### System.String

The text of the message.

## OUTPUTS

## NOTES

## RELATED LINKS

- [Build-KnowITModule](Build-KnowITModule.md)
