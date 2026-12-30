function Update-CallerPreference {
    # https://devblogs.microsoft.com/scripting/weekend-scripter-access-powershell-preference-variables/
    param(
        [ValidateNotNull()]
        [PSTypeName('System.Management.Automation.PSScriptCmdlet')]$ScriptCmdlet = (Get-Variable PSCmdlet -Scope 1 -ValueOnly),

        [ValidateSet('ErrorAction', 'WarningAction', 'Verbose', 'Debug', 'InformationAction', 'ProgressAction', 'Confirm', 'WhatIf')]
        [string[]]$Skip
    )

    $preferenceParameters = @{
        ErrorAction       = 'ErrorActionPreference'
        WarningAction     = 'WarningPreference'
        Verbose           = 'VerbosePreference'
        Debug             = 'DebugPreference'
        InformationAction = 'InformationPreference'
        ProgressAction    = 'ProgressPreference'
        Confirm           = 'ConfirmPreference'
        WhatIf            = 'WhatIfPreference'
    }

    $invocation = $ScriptCmdlet.MyInvocation
    $commandDebug = $invocation.BoundParameters.ContainsKey('Debug')

    if($commandDebug) { Write-Debug "Updating [$($invocation.MyCommand)] Preference variables:" }

    foreach($p in $preferenceParameters.Keys) {
        $var = $preferenceParameters[$p]
        $isParameter = $false

        if($invocation.BoundParameters.ContainsKey($p)) {
            $val = Get-Variable $var -ValueOnly
            $scope = "-$p parameter"
            $isParameter = $true
        }
        elseif($p -in $Skip) {
            $val = Get-Variable -Scope Global -Name $var -ValueOnly
            $scope = 'Global scope'
        }
        else {
            $val = $ScriptCmdlet.GetVariableValue($var)
            $scope = 'Caller scope'
        }

        if($p -eq 'ErrorAction') {
            # WriteCallerError($errorRecord) writes a non-terminating error with the caller's ErrorActionPreference,
            # as a compiled cmdlet does. When -ErrorAction is bound, WriteError uses it and ignores the variable.
            if($commandDebug) { Write-Debug "  CallerErrorAction = '$val' (from $scope)"}

            $ScriptCmdlet | Add-Member -MemberType NoteProperty -Name CallerErrorActionPreference -Value $val -Force
            $ScriptCmdlet | Add-Member -MemberType ScriptMethod -Name WriteCallerError -Force -Value {
                param([System.Management.Automation.ErrorRecord]$ErrorRecord)
                $ErrorActionPreference = $this.CallerErrorActionPreference
                $this.WriteError($ErrorRecord)
            }
            continue
        }

        if($commandDebug) { Write-Debug "  $var = '$val' (from $scope)" }
        if(!$isParameter) {
            Set-Variable -Scope 1 -Name $var -Value $val -WhatIf:$false -Confirm:$false
        }
    }
    # Any failed statement ends the function, even when -ErrorAction is bound.
    # WriteCallerError then reports the error with the caller's preference or -ErrorAction.
    if($commandDebug) { Write-Debug "  Force ErrorAction = 'Stop' at function scope" }
    Set-Variable -Scope 1 -Name 'ErrorActionPreference' -Value 'Stop' -WhatIf:$false -Confirm:$false
}

function Map-Object {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseApprovedVerbs', '', Justification = 'Internal functions')]
    param([scriptblock]$ScriptBlock)

begin {
    $code = "& { process { $ScriptBlock } }"
    $pipeline = [scriptblock]::Create($code).GetSteppablePipeline()
    $pipeline.Begin($true)
}
process {
    $pipeline.Process($_)
}
end {
    $pipeline.End()
}
}