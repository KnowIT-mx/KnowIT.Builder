function ProcessSourceFolders ($ModuleData)
{
    Write-Build "Processing source files in folders: ($($ModuleData.PSSourceFiles -join ', '))..."
    $ModuleData.PublicFiles = [Collections.ArrayList]::new()
    $ModuleData.PrivateFiles = [Collections.ArrayList]::new()

    foreach($path in $ModuleData.PSSourceFiles) {
        [array]$files = Get-ChildItem -Filter $path -Directory |
            Get-ChildItem -Filter '*.ps1' -Recurse
        if(!$files) { continue }
        if($path -in $ModuleData.PSPublicSource) {
            $ModuleData.PublicFiles.AddRange($files)
        }
        else {
            $ModuleData.PrivateFiles.AddRange($files)
        }
    }
    $publicAst = foreach($source in $ModuleData.PublicFiles) {
        $ast = [Management.Automation.Language.Parser]::ParseFile($source.FullName, [ref]$null, [ref]$null)
        $ast.Find({ $args[0] -is [Management.Automation.Language.FunctionDefinitionAst] }, $false)
    }
    if($publicAst) {
        $ModuleData.PublicFunctions = $publicAst.Name
        $ModuleData.Aliases = $publicAst.Body.ParamBlock.Attributes.
            Where({ $_.TypeName.Name -eq 'Alias' }).
            PositionalArguments.Value
    }
    else {
        Write-Warning "No public functions found in source files! Check PSSourceFiles setting."
    }

    Write-Build "  Found $($ModuleData.PublicFunctions.Count) public functions and $($ModuleData.Aliases.Count) aliases"
    Write-Build

    Write-Build "Checking for markdown documentation in: '$($ModuleData.DocsFolder.Replace($ModuleData.ProjectFolder, '.'))'..."
    # Test-Path -Filter returns $true for an existing empty folder, so look for the files themselves
    if(Get-ChildItem $ModuleData.DocsFolder -Filter '*.md' -File -ErrorAction Ignore) {
        Write-Build "  Help file will be generated from markdown files."
        $ModuleData.BuildHelp = $true
    }
    else {
        Write-Build '  No help file will be generated. Markdown files not found.'
        $ModuleData.BuildHelp = $false
    }
    Write-Build
}

function FindCurrentPSM ([string]$ModuleName)
{
    $psm = "$ModuleName.psm1"
    if(Test-Path $psm -PathType Leaf) {
        return $psm
    }

    $files = Get-Item *.psm1
    if(!$files) {
        throw 'No existing .psm1 file found!'
    }
    if($files.Count -gt 1) {
        throw "Found $($files.Count) .psm1 files! Can't merge multiple files."
    }
    return $files.Name
}