param(
    [string]$Version,
    [string]$BuildNumber,
    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

Copy-Item "$PSScriptRoot/src/private/KnowIT.ModuleHelpers.ps1" "$PSScriptRoot/src/template/src/private/"

./run.ps1
Test-KnowITModule
Build-KnowITModule @PSBoundParameters
