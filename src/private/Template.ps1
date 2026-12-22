function GetTemplateFiles ($ModuleData)
{
    # How each template file is applied to an existing module:
    #   Replace : the module does not change it, so it is overwritten
    #   Section : AGENTS.md, keeps the module's own section ('## This module' to the end)
    #   Lines   : .gitignore, the missing lines are appended
    #   Custom  : the module may adapt it: when it differs, the template version is saved as <file>.updated,
    #             or overwrites it with -Force
    #   Skip    : module.psd1 and the module .psm1, which belong to the module
    $modes = @{
        'module.psd1'                          = 'Skip'
        'AGENTS.md'                            = 'Section'
        'CLAUDE.md'                            = 'Replace'
        'dot.gitignore'                        = 'Lines'
        'src/Module.psm1'                      = 'Skip'
        'src/private/KnowIT.ModuleHelpers.ps1' = 'Replace'
    }
    $publicFolder = $ModuleData.PSPublicSource | Select-Object -First 1
    $templateRoot = Join-Path $PSModuleRoot 'template'

    foreach($file in Get-ChildItem $templateRoot -File -Recurse) {
        $templatePath = [IO.Path]::GetRelativePath($templateRoot, $file.FullName).Replace('\', '/')
        $mode = $modes[$templatePath] ?? 'Custom'
        if($mode -eq 'Skip') { continue }

        $path = switch ($templatePath) {
            'src/public/_function.template' { "src/$publicFolder/_function.template" }
            { $_ -like 'dot.*' } { '.' + $_.Substring(4) }
            default { $_ }
        }

        [PSCustomObject]@{
            Path         = $path
            FullPath     = Join-Path $ModuleData.ProjectFolder $path
            TemplateFile = $file.FullName
            Mode         = $mode
        }
    }
}

function MergeTemplateText ([string]$Mode, [string]$Template, [string]$Current)
{
    # Returns the new content of the file, or $null when the template can't be merged safely
    switch ($Mode) {
        'Section' {
            $marker = '(?m)^## This module[ \t]*$'
            $templateMatch = [regex]::Match($Template, $marker)
            $currentMatch = [regex]::Match($Current, $marker)
            if(!$templateMatch.Success -or !$currentMatch.Success) {
                return $null
            }
            return $Template.Substring(0, $templateMatch.Index) + $Current.Substring($currentMatch.Index)
        }
        'Lines' {
            $currentLines = $Current.Split("`n").ForEach({ $_.Trim() })
            $missing = $Template.Split("`n").ForEach({ $_.Trim() }).
                Where({ $_ -and !$_.StartsWith('#') -and $_ -cnotin $currentLines })
            if(!$missing) {
                return $Current
            }
            $text = $Current.TrimEnd("`n")
            $text += "`n`n# From the KnowIT.Builder template`n" + ($missing -join "`n") + "`n"
            return $text
        }
        default {
            return $Template
        }
    }
}
