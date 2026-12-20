BeforeAll {
    $helpersPath = Join-Path $PSScriptRoot '../../src/private/KnowIT.ModuleHelpers.ps1'

    # The helpers run in a module, as in a built module: the test code is the caller,
    # in another session state, so the module functions do not see its variables.
    $moduleCode = {
        param($HelpersPath)
        . $HelpersPath

        function Get-TestPreference {
            [CmdletBinding(SupportsShouldProcess)]
            param([string[]]$Skip, [switch]$Twice, [switch]$NoArgument)

            try {
                if($NoArgument) { Update-CallerPreference }
                elseif($Skip) { Update-CallerPreference $PSCmdlet -Skip $Skip }
                else { Update-CallerPreference $PSCmdlet }
                if($Twice) { Update-CallerPreference $PSCmdlet }

                [PSCustomObject]@{
                    ErrorAction       = "$ErrorActionPreference"
                    WarningAction     = "$WarningPreference"
                    Verbose           = "$VerbosePreference"
                    Debug             = "$DebugPreference"
                    InformationAction = "$InformationPreference"
                    ProgressAction    = "$ProgressPreference"
                    Confirm           = "$ConfirmPreference"
                    WhatIf            = [bool]$WhatIfPreference
                    CallerErrorAction = "$($PSCmdlet.CallerErrorActionPreference)"
                }
            }
            catch {
                $PSCmdlet.WriteCallerError($_)
            }
        }

        # The public function pattern, with a statement that fails between two outputs
        function Get-TestItem {
            [CmdletBinding()]
            param([string]$Path, [string[]]$Skip)

            try {
                if($Skip) { Update-CallerPreference $PSCmdlet -Skip $Skip }
                else { Update-CallerPreference $PSCmdlet }
                'before'
                Get-Item $Path
                'after'
            }
            catch {
                $PSCmdlet.WriteCallerError($_)
            }
        }

        # A public function that calls another one of the same module
        function Get-TestOuter {
            [CmdletBinding()]
            param([string]$Path)

            try {
                Update-CallerPreference $PSCmdlet
                Get-TestItem $Path
                'outer after'
            }
            catch {
                $PSCmdlet.WriteCallerError($_)
            }
        }

        Export-ModuleMember -Function Get-TestPreference, Get-TestItem, Get-TestOuter
    }
    $testModule = New-Module -Name CallerPreferenceTest -ScriptBlock $moduleCode -ArgumentList $helpersPath |
        Import-Module -PassThru

    # Runs $Code as the caller of the module functions, with the given ErrorActionPreference,
    # and returns what the caller saw.
    function InvokeCaller ([scriptblock]$Code, [string]$Preference = 'Continue')
    {
        $ErrorActionPreference = $Preference
        $result = @{ Output = @(); Errors = @(); Terminating = $null }
        try {
            & $Code 2>&1 | ForEach-Object {
                if($_ -is [Management.Automation.ErrorRecord]) { $result.Errors += $_ }
                else { $result.Output += $_ }
            }
        }
        catch {
            $result.Terminating = $_
        }
        return [PSCustomObject]$result
    }

    $missing = Join-Path $TestDrive 'no-such-item'
}

AfterAll {
    Remove-Module $testModule -Force
}

Describe 'Update-CallerPreference' {

    Context 'Preference variables' {

        It 'copies the preference variables of the caller' {
            $r = & {
                $WarningPreference = 'Stop'
                $VerbosePreference = 'Continue'
                $DebugPreference = 'Continue'
                $InformationPreference = 'Continue'
                $ProgressPreference = 'Stop'
                $ConfirmPreference = 'Low'
                $WhatIfPreference = $true
                Get-TestPreference
            }
            $r.WarningAction | Should -Be 'Stop'
            $r.Verbose | Should -Be 'Continue'
            $r.Debug | Should -Be 'Continue'
            $r.InformationAction | Should -Be 'Continue'
            $r.ProgressAction | Should -Be 'Stop'
            $r.Confirm | Should -Be 'Low'
            $r.WhatIf | Should -BeTrue
        }

        It 'uses the value of the global scope for -Skip' {
            $globalVerbose = $global:VerbosePreference
            try {
                $global:VerbosePreference = 'SilentlyContinue'
                $r = & {
                    $VerbosePreference = 'Continue'
                    $WarningPreference = 'Stop'
                    Get-TestPreference -Skip Verbose
                }
                $r.Verbose | Should -Be 'SilentlyContinue'
                $r.WarningAction | Should -Be 'Stop'
            }
            finally {
                $global:VerbosePreference = $globalVerbose
            }
        }

        It 'gives precedence to common parameters passed explicitly' {
            $r = & {
                $VerbosePreference = 'Continue'
                $WarningPreference = 'SilentlyContinue'
                $InformationPreference = 'SilentlyContinue'
                $WhatIfPreference = $false
                Get-TestPreference -Verbose:$false -WarningAction Stop -InformationAction Continue -WhatIf
            }
            $r.Verbose | Should -Be 'SilentlyContinue'
            $r.WarningAction | Should -Be 'Stop'
            $r.InformationAction | Should -Be 'Continue'
            $r.WhatIf | Should -BeTrue
        }

        It 'keeps copying the other caller preferences with -<Name>' -ForEach @(
            @{ Name = 'ErrorAction'; Value = 'Continue'; Property = 'CallerErrorAction'; FromParameter = 'Continue' }
            @{ Name = 'WarningAction'; Value = 'Continue'; Property = 'WarningAction'; FromParameter = 'Continue' }
            @{ Name = 'Verbose'; Value = $false; Property = 'Verbose'; FromParameter = 'SilentlyContinue' }
            @{ Name = 'Debug'; Value = $false; Property = 'Debug'; FromParameter = 'SilentlyContinue' }
            @{ Name = 'InformationAction'; Value = 'SilentlyContinue'; Property = 'InformationAction'; FromParameter = 'SilentlyContinue' }
            if($PSVersionTable.PSVersion -ge [version]'7.4') {
                @{ Name = 'ProgressAction'; Value = 'Continue'; Property = 'ProgressAction'; FromParameter = 'Continue' }
            }
            @{ Name = 'Confirm'; Value = $false; Property = 'Confirm'; FromParameter = 'None' }
            @{ Name = 'WhatIf'; Value = $false; Property = 'WhatIf'; FromParameter = $false }
        ) {
            # The caller values differ from the defaults and from the value passed in the parameter
            $expected = @{
                CallerErrorAction = 'SilentlyContinue'
                WarningAction     = 'Stop'
                Verbose           = 'Continue'
                Debug             = 'Continue'
                InformationAction = 'Continue'
                ProgressAction    = 'Stop'
                Confirm           = 'Low'
                WhatIf            = $true
            }
            if($PSVersionTable.PSVersion -lt [version]'7.4') { $expected.Remove('ProgressAction') }
            $expected[$Property] = $FromParameter

            $params = @{ $Name = $Value }
            $r = & {
                $ErrorActionPreference = 'SilentlyContinue'
                $WarningPreference = 'Stop'
                $VerbosePreference = 'Continue'
                $DebugPreference = 'Continue'
                $InformationPreference = 'Continue'
                $ProgressPreference = 'Stop'
                $ConfirmPreference = 'Low'
                $WhatIfPreference = $true
                Get-TestPreference @params
            }
            $r.ErrorAction | Should -Be 'Stop'
            foreach($key in $expected.Keys) {
                $r.$key | Should -Be $expected[$key] -Because "$key must come from the caller or from -$Name"
            }
        }

        It 'gives precedence to -ProgressAction' -Skip:($PSVersionTable.PSVersion -lt [version]'7.4') {
            $r = & {
                $ProgressPreference = 'Continue'
                Get-TestPreference -ProgressAction SilentlyContinue
            }
            $r.ProgressAction | Should -Be 'SilentlyContinue'
        }

        It 'takes $PSCmdlet from the calling function when it is not passed' {
            $r = & {
                $VerbosePreference = 'Continue'
                Get-TestPreference -NoArgument
            }
            $r.Verbose | Should -Be 'Continue'
            $r.ErrorAction | Should -Be 'Stop'
        }

        It 'can run twice in the same function' {
            $r = InvokeCaller { Get-TestPreference -Twice }
            $r.Errors | Should -BeNullOrEmpty
            $r.Output.ErrorAction | Should -Be 'Stop'
        }

        It 'writes the values it sets as debug messages with -Debug' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
            # Windows PowerShell 5.1 turns -Debug into Inquire, which prompts
            $messages = & {
                $VerbosePreference = 'Continue'
                Get-TestPreference -Debug 5>&1
            } | Where-Object { $_ -is [Management.Automation.DebugRecord] } | ForEach-Object Message
            $messages | Should -Contain 'Updating [Get-TestPreference] Preference variables:'
            $messages | Should -Contain "  VerbosePreference = 'Continue' (from Caller scope)"
            $messages | Should -Contain "  DebugPreference = 'Continue' (from -Debug parameter)"
            $messages | Should -Contain "  Force ErrorAction = 'Stop' at function scope"
        }
    }

    Context 'ErrorActionPreference inside the function' {

        It 'is Stop with the caller preference <_>' -ForEach 'Continue', 'SilentlyContinue', 'Stop' {
            $r = InvokeCaller { Get-TestPreference } -Preference $_
            $r.Output.ErrorAction | Should -Be 'Stop'
            $r.Output.CallerErrorAction | Should -Be $_
        }

        It 'is Stop with -ErrorAction <_>' -ForEach 'Continue', 'SilentlyContinue', 'Ignore' {
            $action = $_
            $r = InvokeCaller { Get-TestPreference -ErrorAction $action }
            $r.Output.ErrorAction | Should -Be 'Stop'
        }

        It 'saves the global value for WriteCallerError with -Skip ErrorAction' {
            $globalErrorAction = $global:ErrorActionPreference
            try {
                $global:ErrorActionPreference = 'SilentlyContinue'
                $r = InvokeCaller { Get-TestPreference -Skip ErrorAction } -Preference 'Stop'
                $r.Output.CallerErrorAction | Should -Be 'SilentlyContinue'
            }
            finally {
                $global:ErrorActionPreference = $globalErrorAction
            }
        }
    }

    # The expected results are those of a compiled cmdlet (Get-Item) in the same cases:
    # a failure ends the processing, and the error is non-terminating unless the caller
    # or -ErrorAction asks to stop.
    Context 'Errors reported with WriteCallerError' {

        It 'writes a non-terminating error with the default preference' {
            $r = InvokeCaller { Get-TestItem $missing }
            $r.Terminating | Should -BeNullOrEmpty
            $r.Output | Should -Be @('before')
            $r.Errors | Should -HaveCount 1
        }

        It 'attributes the error to the function and keeps the original exception' {
            $r = InvokeCaller { Get-TestItem $missing }
            $r.Errors[0].InvocationInfo.MyCommand.Name | Should -Be 'Get-TestItem'
            $r.Errors[0].Exception | Should -BeOfType ([Management.Automation.ItemNotFoundException])
        }

        It 'is terminating when the caller preference is Stop' {
            $r = InvokeCaller { Get-TestItem $missing } -Preference 'Stop'
            $r.Terminating | Should -Not -BeNullOrEmpty
            $r.Terminating.Exception | Should -BeOfType ([Management.Automation.ItemNotFoundException])
            $r.Output | Should -Be @('before')
        }

        It 'continues silently when the caller preference is SilentlyContinue' {
            $code = {
                $output = Get-TestItem $missing -ErrorVariable errorVar
                [PSCustomObject]@{ Output = $output; Recorded = @($errorVar) }
            }
            $r = InvokeCaller $code -Preference 'SilentlyContinue'
            $r.Terminating | Should -BeNullOrEmpty
            $r.Errors | Should -BeNullOrEmpty
            $r.Output.Output | Should -Be @('before')
            # As with a compiled cmdlet, the error is still recorded
            $r.Output.Recorded[-1].Exception | Should -BeOfType ([Management.Automation.ItemNotFoundException])
        }

        It 'stops the processing with -ErrorAction SilentlyContinue' {
            $r = InvokeCaller { Get-TestItem $missing -ErrorAction SilentlyContinue }
            $r.Terminating | Should -BeNullOrEmpty
            $r.Output | Should -Be @('before')
            $r.Errors | Should -BeNullOrEmpty
        }

        It 'stops the processing with -ErrorAction Ignore' {
            $r = InvokeCaller { Get-TestItem $missing -ErrorAction Ignore }
            $r.Terminating | Should -BeNullOrEmpty
            $r.Output | Should -Be @('before')
            $r.Errors | Should -BeNullOrEmpty
        }

        It 'is terminating with -ErrorAction Stop' {
            $r = InvokeCaller { Get-TestItem $missing -ErrorAction Stop }
            $r.Terminating | Should -Not -BeNullOrEmpty
            $r.Output | Should -Be @('before')
        }

        It 'gives precedence to -ErrorAction <Action> over the caller preference <Preference>' -ForEach @(
            @{ Action = 'Continue'; Preference = 'Stop'; Terminating = $false }
            @{ Action = 'Stop'; Preference = 'SilentlyContinue'; Terminating = $true }
        ) {
            $action = $Action
            $r = InvokeCaller { Get-TestItem $missing -ErrorAction $action } -Preference $Preference
            [bool]$r.Terminating | Should -Be $Terminating
            $r.Output | Should -Be @('before')
        }

        It 'uses the global preference with -Skip ErrorAction' {
            $globalErrorAction = $global:ErrorActionPreference
            try {
                $global:ErrorActionPreference = 'Continue'
                $r = InvokeCaller { Get-TestItem $missing -Skip ErrorAction } -Preference 'Stop'
                $r.Terminating | Should -BeNullOrEmpty
                $r.Errors | Should -HaveCount 1
            }
            finally {
                $global:ErrorActionPreference = $globalErrorAction
            }
        }

        It 'reports a single error from the outer function when two functions are nested' {
            $r = InvokeCaller { Get-TestOuter $missing }
            $r.Terminating | Should -BeNullOrEmpty
            $r.Output | Should -Be @('before')
            $r.Errors | Should -HaveCount 1
            $r.Errors[0].InvocationInfo.MyCommand.Name | Should -Be 'Get-TestOuter'
        }
    }
}

Describe 'KnowIT.ModuleHelpers.ps1' {

    It 'is identical in the template' {
        $source = Join-Path $PSScriptRoot '../../src/private/KnowIT.ModuleHelpers.ps1'
        $template = Join-Path $PSScriptRoot '../../src/template/src/private/KnowIT.ModuleHelpers.ps1'
        (Get-FileHash $template).Hash | Should -Be (Get-FileHash $source).Hash
    }
}
