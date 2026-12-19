param(
    [string]$Version,
    [string]$BuildNumber,
    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

./run.ps1
Test-KnowITModule
Build-KnowITModule @PSBoundParameters
