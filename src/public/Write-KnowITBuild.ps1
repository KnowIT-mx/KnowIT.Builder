function Write-KnowITBuild {
    <#
    .SYNOPSIS
    Writes a build progress message to the host.
    #>

    [CmdletBinding()]
    [Alias('Out-Build')]
    param(
        [Parameter(Position = 0, ParameterSetName = 'Message',
                ValueFromPipeline)]
        [string]$Message,

        [Parameter(Position = 1, ParameterSetName = 'Message')]
        [ConsoleColor]$Color = 'Blue',

        [Parameter(Mandatory, ParameterSetName = 'BlankLine')]
        [Alias('LineBreak')]
        [switch]$BlankLine
    )

begin {
    Update-CallerPreference $PSCmdlet
    if($BlankLine) { Write-Host }
}

process {
    try {
        if($PSCmdlet.ParameterSetName -eq 'BlankLine') {
            return
        }
        Write-Host "[BUILD] $Message" -ForegroundColor $Color
    }
    catch {
        $PSCmdlet.WriteCallerError($_)
    }
}

}