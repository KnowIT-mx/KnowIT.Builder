# KnowIT.Builder runs only on PowerShell 7.4+, but the Windows PowerShell job of dev-build.ps1 also
# discovers this file: there the tests are not declared, because Pester would still run their setup
if($PSVersionTable.PSEdition -eq 'Desktop') { return }

Describe 'Update-KnowITModuleTemplate' {
    BeforeAll {
        # Use the module loaded by the session (run.ps1 or -OutputModulePath), or the sources
        if(!(Get-Module KnowIT.Builder)) {
            Import-Module (Join-Path $PSScriptRoot '../../src/KnowIT.Builder.psm1') -Force
        }
        $templateRoot = Join-Path (Get-Module KnowIT.Builder).ModuleBase 'template'
        $env:TERM_PROGRAM = $null

        function Invoke-Git {
            $gitArgs = @('-C', $script:project, '-c', 'user.name=Test', '-c', 'user.email=test@example.com', '-c', 'commit.gpgsign=false') + $args
            $output = & git @gitArgs 2>&1
            if($LASTEXITCODE -ne 0) { throw "git $args failed: $output" }
            $output
        }

        function Save-Project {
            $null = Invoke-Git add -A
            $null = Invoke-Git commit -q -m 'test' --allow-empty
        }

        function Get-ProjectText ([string]$Path) {
            [IO.File]::ReadAllText((Join-Path $script:project $Path)).Replace("`r`n", "`n")
        }

        function Set-ProjectText ([string]$Path, [string]$Text) {
            [IO.File]::WriteAllText((Join-Path $script:project $Path), $Text, [Text.UTF8Encoding]::new($true))
        }

        function Get-TemplateText ([string]$Path) {
            [IO.File]::ReadAllText((Join-Path $templateRoot $Path)).Replace("`r`n", "`n")
        }

        function Update-Template {
            Update-KnowITModuleTemplate -ProjectFolder $script:project @args 6>$null
        }
    }

    BeforeEach {
        $name = 'KnowIT.T' + [guid]::NewGuid().ToString('N').Substring(0, 8)
        $null = New-KnowITModule -Name $name -Path $TestDrive -SkipGitInit 6>$null
        $script:project = Join-Path $TestDrive $name
        # The test creates the repository itself: naming the initial branch avoids the hints of git init
        $null = Invoke-Git init -q -b main
        Save-Project
    }

    Context 'In a clean Git repository' {
        It 'Does nothing in a project created with the same template' {
            $result = Update-Template
            $result | Should -BeNullOrEmpty
            Invoke-Git status --porcelain | Should -BeNullOrEmpty
        }

        It 'Considers up to date a file that differs only in line endings' {
            $text = Get-ProjectText 'CLAUDE.md'
            Set-ProjectText 'CLAUDE.md' $text.Replace("`n", "`r`n")
            Save-Project

            Update-Template | Should -BeNullOrEmpty
        }

        It 'Creates the missing files' {
            Remove-Item (Join-Path $project 'CLAUDE.md')
            Remove-Item (Join-Path $project 'dev-build.ps1')
            Save-Project

            $result = Update-Template
            $result.Path | Should -Be 'CLAUDE.md', 'dev-build.ps1'
            $result.Action | Should -Be 'Created', 'Created'
            $result[0].PSObject.TypeNames | Should -Contain 'KnowIT.Builder.TemplateFile'
            Get-ProjectText 'CLAUDE.md' | Should -BeExactly (Get-TemplateText 'CLAUDE.md')
        }

        It 'Overwrites the files that come from KnowIT.Builder, keeping the BOM' {
            $helpers = 'src/private/KnowIT.ModuleHelpers.ps1'
            Set-ProjectText $helpers ((Get-ProjectText $helpers) + "`n# old version`n")
            Save-Project

            $result = Update-Template
            $result.Path | Should -Be $helpers
            $result.Action | Should -Be 'Updated'
            Get-ProjectText $helpers | Should -BeExactly (Get-TemplateText $helpers)
            $bytes = [IO.File]::ReadAllBytes((Join-Path $project $helpers))
            $bytes[0..2] | Should -Be 0xEF, 0xBB, 0xBF
        }

        It 'Updates AGENTS.md and keeps the section of the module' {
            $text = Get-ProjectText 'AGENTS.md'
            $text = $text.Replace('## Project layout', '## Old layout') + "`nNotes of this module.`n"
            Set-ProjectText 'AGENTS.md' $text
            Save-Project

            $result = Update-Template
            $result.Action | Should -Be 'Updated'
            $updated = Get-ProjectText 'AGENTS.md'
            $updated | Should -Match '## Project layout'
            $updated | Should -Not -Match '## Old layout'
            $updated | Should -Match 'Notes of this module\.'
        }

        It 'Appends to .gitignore only the missing lines' {
            Set-ProjectText '.gitignore' "out`nmy-local-folder`n"
            Save-Project

            $result = Update-Template
            $result.Action | Should -Be 'Updated'
            $lines = (Get-ProjectText '.gitignore').Split("`n")
            $lines | Should -Contain 'my-local-folder'
            $lines | Should -Contain '.env'
            @($lines | Where-Object { $_ -eq 'out' }).Count | Should -Be 1
        }

        It 'Saves a .updated file for a file the module may have adapted' {
            Set-ProjectText 'run.ps1' "# adapted by the module`n"
            Save-Project

            $result = Update-KnowITModuleTemplate -ProjectFolder $project -WarningVariable warnings 3>$null 6>$null
            $result.Path | Should -Be 'run.ps1.updated'
            $result.Action | Should -Be 'Proposed'
            $warnings | Should -Match "'run\.ps1'.*-Force"
            Get-ProjectText 'run.ps1' | Should -BeExactly "# adapted by the module`n"
            Get-ProjectText 'run.ps1.updated' | Should -BeExactly (Get-TemplateText 'run.ps1')
        }

        It 'Saves a .updated file for an AGENTS.md without the module section' {
            Set-ProjectText 'AGENTS.md' "# My own guide`n"
            Save-Project

            $result = Update-Template 3>$null
            $result.Path | Should -Be 'AGENTS.md.updated'
            Get-ProjectText 'AGENTS.md' | Should -BeExactly "# My own guide`n"
        }

        It 'Overwrites with -Force the files that cannot be updated safely' {
            Set-ProjectText 'run.ps1' "# adapted by the module`n"
            Set-ProjectText 'AGENTS.md' "# My own guide`n"
            Save-Project

            $result = Update-Template -Force
            $result.Path | Should -Be 'AGENTS.md', 'run.ps1'
            $result.Action | Should -Be 'Updated', 'Updated'
            Get-ProjectText 'run.ps1' | Should -BeExactly (Get-TemplateText 'run.ps1')
            Test-Path (Join-Path $project 'run.ps1.updated') | Should -BeFalse
        }

        It 'Never changes module.psd1 or the module .psm1' {
            $psm = "src/$(Split-Path $project -Leaf).psm1"
            Set-ProjectText $psm "# initialization of the module`n"
            $psd = Get-ProjectText 'module.psd1'
            Save-Project

            Update-Template -Force | Should -BeNullOrEmpty
            Get-ProjectText $psm | Should -BeExactly "# initialization of the module`n"
            Get-ProjectText 'module.psd1' | Should -BeExactly $psd
        }

        It 'Uses the public folder of module.psd1 for _function.template' {
            $psd = (Get-ProjectText 'module.psd1') -replace "PSSourceFiles\s*=.*", "PSSourceFiles = @{ Public = 'api'; Private = 'private' }"
            Set-ProjectText 'module.psd1' $psd
            Save-Project

            $result = Update-Template
            $result.Path | Should -Be 'src/api/_function.template'
            $result.Action | Should -Be 'Created'
        }
    }

    Context 'With uncommitted changes' {
        BeforeEach {
            Set-ProjectText 'run.ps1' "# adapted by the module`n"
            Remove-Item (Join-Path $project 'CLAUDE.md')
        }

        It 'Fails and changes nothing, also with -Force' {
            { Update-Template -ErrorAction Stop } | Should -Throw '*uncommitted changes*'
            { Update-Template -Force -ErrorAction Stop } | Should -Throw '*uncommitted changes*'
            Test-Path (Join-Path $project 'CLAUDE.md') | Should -BeFalse
            Get-ProjectText 'run.ps1' | Should -BeExactly "# adapted by the module`n"
        }

        It 'Shows the changes with -WhatIf, without writing' {
            $result = Update-Template -WhatIf -ErrorAction Stop 3>$null
            $result | Should -BeNullOrEmpty
            Test-Path (Join-Path $project 'CLAUDE.md') | Should -BeFalse
            Test-Path (Join-Path $project 'run.ps1.updated') | Should -BeFalse
        }
    }

    Context 'Outside a Git repository' {
        BeforeEach {
            Remove-Item (Join-Path $project '.git') -Recurse -Force
        }

        It 'Only adds new files and ignores -Force, with a warning' {
            $helpers = 'src/private/KnowIT.ModuleHelpers.ps1'
            Set-ProjectText $helpers "# old version`n"
            Set-ProjectText 'run.ps1' "# adapted by the module`n"
            Set-ProjectText 'AGENTS.md' ((Get-ProjectText 'AGENTS.md').Replace('## Project layout', '## Old layout'))
            Remove-Item (Join-Path $project 'CLAUDE.md')

            $result = Update-KnowITModuleTemplate -ProjectFolder $project -Force -WarningVariable warnings 3>$null 6>$null
            $result.Path | Should -Be 'AGENTS.md.updated', 'CLAUDE.md', 'run.ps1.updated', "$helpers.updated"
            $result.Action | Should -Be 'Proposed', 'Created', 'Proposed', 'Proposed'
            $warnings[0] | Should -Match 'not in a Git repository'

            Get-ProjectText $helpers | Should -BeExactly "# old version`n"
            Get-ProjectText 'run.ps1' | Should -BeExactly "# adapted by the module`n"
            Get-ProjectText 'AGENTS.md' | Should -Match '## Old layout'
            # The .updated of a file that can be merged has the merged version
            Get-ProjectText 'AGENTS.md.updated' | Should -BeExactly (Get-TemplateText 'AGENTS.md')
        }
    }
}
