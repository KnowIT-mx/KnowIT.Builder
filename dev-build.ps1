$ErrorActionPreference = 'Stop'

Copy-Item "$PSScriptRoot/src/private/KnowIT.ModuleHelpers.ps1" "$PSScriptRoot/src/template/src/private/"

./run.ps1
Test-KnowITModule

# KnowIT.ModuleHelpers.ps1 ships in generated modules, which may target Windows PowerShell 5.1
if($IsWindows) {
    # Windows PowerShell may not see the Pester 5+ installed for PowerShell 7: put its modules folder first
    $pester = Get-Module Pester -ListAvailable | Where-Object Version -ge '5.0' | Sort-Object Version -Descending | Select-Object -First 1
    $modulesFolder = Split-Path (Split-Path $pester.ModuleBase)
    $init = [scriptblock]::Create("`$env:PSModulePath = '$modulesFolder;' + `$env:PSModulePath")
    Test-KnowITModule -AsJob -JobVersion 5.1 -InitializationScript $init
}

Build-KnowITModule -Version '1.0.x-development'
