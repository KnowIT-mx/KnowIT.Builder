function Update-KnowITModuleTemplate {
    <#
    .SYNOPSIS
    Updates the files of a KnowIT module project that come from the KnowIT.Builder template.
    #>

    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Alias('Path')]
        [string]$ProjectFolder,

        [switch]$Force
    )

    try {
        Update-CallerPreference $PSCmdlet

        $moduleData = GetModuleFileData $ProjectFolder
        Write-Build "Update module '$($moduleData.ModuleName)' from the KnowIT.Builder template" Yellow

        # Every change must be reviewable in the diff, so the Git working tree must be clean (a preview changes nothing).
        # Without Git, existing files are never changed: only new files are added
        $inGit = IsGitRepository $moduleData.ProjectFolder
        if(!$inGit) {
            Write-Warning "The project is not in a Git repository: only new files are added (missing files, and '<file>.updated' for the files that changed), and -Force is ignored. Initialize a Git repository and commit the project, so the update can be reviewed and undone."
            $Force = $false
        }
        elseif(!$WhatIfPreference) {
            AssertCleanGitTree $moduleData.ProjectFolder
        }

        $changes = foreach($file in GetTemplateFiles $moduleData) {
            $template = ReadTextFile $file.TemplateFile
            $change = @{ Path = $file.Path; FullPath = $file.FullPath; Bom = $template.Bom }

            if(!(Test-Path $file.FullPath -PathType Leaf)) {
                $change + @{ Action = 'Created'; Text = $template.Text }
                continue
            }

            $current = ReadTextFile $file.FullPath
            $text = MergeTemplateText $file.Mode $template.Text $current.Text
            if($null -ne $text -and $text -ceq $current.Text) {
                Write-Verbose "Up to date: $($file.Path)"
                continue
            }
            $safe = $file.Mode -ne 'Custom' -and $null -ne $text
            if($safe -and $inGit) {
                $change + @{ Action = 'Updated'; Text = $text }
            }
            elseif($Force) {
                $change + @{ Action = 'Updated'; Text = $template.Text }
            }
            else {
                # Can't be updated safely, or there is no Git to review it: save the new version next to it, to merge by hand
                $change.Path += '.updated'
                $change.FullPath += '.updated'
                $change + @{ Action = 'Proposed'; Text = $safe ? $text : $template.Text; Original = $file.Path }
            }
        }

        foreach($change in $changes) {
            $operation = switch ($change.Action) {
                'Created' { 'Create from the KnowIT.Builder template' }
                'Updated' { 'Update from the KnowIT.Builder template' }
                'Proposed' { "Save the template version of '$($change.Original)'" }
            }
            if(!$PSCmdlet.ShouldProcess($change.Path, $operation)) {
                continue
            }

            $folder = Split-Path $change.FullPath
            if(!(Test-Path $folder -PathType Container)) {
                $null = New-Item $folder -ItemType Directory -Force
            }
            [IO.File]::WriteAllText($change.FullPath, $change.Text, [Text.UTF8Encoding]::new($change.Bom))
            Write-Build "  $($change.Action): $($change.Path)"
            if($change.Action -eq 'Proposed') {
                $forceHint = $inGit ? ', or use -Force to overwrite the file' : ''
                Write-Warning "'$($change.Original)' differs from the template and was not changed: the new version was saved as '$($change.Path)'. Merge it by hand and delete it$forceHint."
            }

            [PSCustomObject]@{
                PSTypeName = 'KnowIT.Builder.TemplateFile'
                Path       = $change.Path
                Action     = $change.Action
            }
        }

        if(!$changes) {
            Write-Build '  The module is up to date with the template.'
        }
    }
    catch {
        $PSCmdlet.WriteCallerError($_)
    }
}