
function Get-KnowITModuleInfo {
    <#
    .SYNOPSIS
    Gets the data of a KnowIT module project.
    #>

    [CmdletBinding()]
    [Alias('moduleinfo')]
    param(
        [Alias('Path')]
        [string]$ProjectFolder
    )

    try {
        Update-CallerPreference $PSCmdlet

        $data = GetModuleFileData $ProjectFolder
        [PSCustomObject]$data
        $null = ValidateVersion $data.Version
    }
    catch {
        $PSCmdlet.WriteCallerError($_)
    }
}
