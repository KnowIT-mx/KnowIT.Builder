function BuildPSM ($ModuleData)
{
    $ErrorActionPreference = 'Stop'

    $moduleName = $ModuleData.ModuleName
    $output = $moduleData.OutputFolder

    Write-Build "Building module file: '$moduleName.psm1'..."

    if(Test-Path $output) {
        $null = Remove-Item $output -Recurse -Force
    }
    $null = New-Item $output -ItemType Directory -Force

    $sourceBuilder = [Text.StringBuilder]::new()
    $usings = [Collections.Generic.SortedSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $requires = [Collections.Generic.SortedSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

    [void]$sourceBuilder.AppendLine("`n#region === Public functions ===")
    foreach($source in $ModuleData.PublicFiles) {
        [void]$sourceBuilder.AppendLine("`n### Source file: '$($source.Name)' ###")
        Get-Content $source | ParseSource $sourceBuilder $usings $requires
    }
    [void]$sourceBuilder.AppendLine("`n#endregion")

    [void]$sourceBuilder.AppendLine("`n#region === Private functions ===")
    foreach($source in $ModuleData.PrivateFiles) {
        [void]$sourceBuilder.AppendLine("`n### Source file: '$($source.Name)' ###")
        Get-Content $source | ParseSource $sourceBuilder $usings $requires
    }
    [void]$sourceBuilder.AppendLine("`n#endregion")

    if($ModuleData.MergePSM) {
        $sourcePSM = FindCurrentPSM $moduleName
        Write-Build "  Merging '$sourcePSM' file..."
        [void]$sourceBuilder.AppendLine("`n#region === Source .psm1 file ===")
        Get-Content $sourcePSM | ParseSource $sourceBuilder $usings $requires -SkipRegion '=== .Source files ==='
        [void]$sourceBuilder.AppendLine("`n#endregion")
    }

    # using directives must be at the top of the file
    if($usings.Count -gt 0) {
        [void]$sourceBuilder.Insert(0, "$($usings -join "`n")`n")
    }

    if($requires.Count -gt 0) {
        Write-Build '  Procesing Required Modules...'
        $ModuleData.ExternalModules.ForEach({ [void]$requires.Add($_) })
        $ModuleData.ExternalModules = $requires
    }

    if($ModuleData.BuildHelp) {
        Write-Build '  Replacing comment-based help of documented commands with .EXTERNALHELP...'
        SetExternalHelp $sourceBuilder $ModuleData.CommandHelp.Title "$moduleName-Help.xml"
    }

    $sourceBuilder.ToString() | Set-Content "$($ModuleData.OutputFolder)/$moduleName.psm1" -Encoding utf8BOM
}


# Replaces the comment-based help of the given functions with an .EXTERNALHELP comment, because
# Get-Help prefers comment-based help over the help file built from markdown.
# Works on PowerShell tokens, so text inside strings is never touched: only block comments with a
# help keyword are replaced, and only where PowerShell reads function help from (before the
# function keyword, at the start of its body or at the end of its body).
# Edits the given StringBuilder in place; the parser needs the code as a string to find the offsets.
function SetExternalHelp ([Text.StringBuilder]$Builder, [string[]]$Commands, [string]$HelpFile)
{
    $tokens = $null
    $ast = [Management.Automation.Language.Parser]::ParseInput($Builder.ToString(), [ref]$tokens, [ref]$null)
    $functions = $ast.FindAll({
        param($node)
        $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -in $Commands
    }, $false)

    $codeTokens = $tokens.Where({ $_.Kind -notin 'Comment', 'NewLine', 'LineContinuation', 'EndOfInput' })
    $helpKeyword = '(?m)^\s*\.(SYNOPSIS|DESCRIPTION|PARAMETER|EXAMPLE|INPUTS|OUTPUTS|NOTES|LINK|COMPONENT|ROLE|FUNCTIONALITY)\b'
    $helpComments = $tokens.Where({ $_.Kind -eq 'Comment' -and $_.Text.StartsWith('<#') -and $_.Text -match $helpKeyword })

    $toReplace = @{}
    foreach($function in $functions) {
        $start = $function.Extent.StartOffset
        $bodyStart = $function.Body.Extent.StartOffset
        $bodyEnd = $function.Body.Extent.EndOffset
        $previousEnd = $codeTokens.Where({ $_.Extent.EndOffset -le $start }, 'Last', 1).Extent.EndOffset ?? 0
        $firstInBody = $codeTokens.Where({ $_.Extent.StartOffset -gt $bodyStart }, 'First', 1).Extent.StartOffset
        $lastInBody = $codeTokens.Where({ $_.Extent.EndOffset -lt $bodyEnd }, 'Last', 1).Extent.EndOffset

        $ranges = ($previousEnd, $start), ($bodyStart, $firstInBody), ($lastInBody, $bodyEnd)
        foreach($comment in $helpComments) {
            foreach($range in $ranges) {
                if($comment.Extent.StartOffset -ge $range[0] -and $comment.Extent.EndOffset -le $range[1]) {
                    $toReplace[$comment.Extent.StartOffset] = $comment.Extent
                }
            }
        }
    }

    # Replace from the end of the code, so the offsets of the remaining comments stay valid
    foreach($extent in $toReplace.Values | Sort-Object StartOffset -Descending) {
        [void]$Builder.Remove($extent.StartOffset, $extent.EndOffset - $extent.StartOffset)
        [void]$Builder.Insert($extent.StartOffset, "# .EXTERNALHELP $HelpFile")
    }
}


filter ParseSource ($Builder, $Usings, $Requires, $SkipRegion)
{
begin {
    $skipPattern = [string]::IsNullOrWhiteSpace($SkipRegion) ?
        '^#region\ SKIP_BUILD' :
        "^#region\ (SKIP_BUILD|$([regex]::Escape($SkipRegion)))"
    $skipping = $false
    $lineNumber = 0
}

process {
    $lineNumber++
    switch -Regex ($_) {
        '^\s*using' {
            [void]$Usings.Add($_.Trim())
            break
        }
        '^\s*#requires -Modules\s*(.*)' {
            $Matches[1].Split(',').
                ForEach({ [void]$Requires.Add($_.Trim()) })
            break
        }
        $skipPattern {
            if($skipping) { throw "Nested skipped regions are not supported. Line: $lineNumber" }
            $skipping = $true
            break
        }
        '^#endregion' {
            if(!$skipping) {
                [void]$SourceBuilder.AppendLine($_)
            }
            else { $skipping = $false }
        }
        default {
            if(!$skipping) { [void]$SourceBuilder.AppendLine($_) }
        }
    }
}
}
