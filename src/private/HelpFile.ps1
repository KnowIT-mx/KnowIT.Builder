function AssertPlatyPSModule {
    $platyps = Get-Module -Name Microsoft.PowerShell.PlatyPS -ListAvailable -Verbose:$false
    | Sort-Object -Property Version -Descending
    | Select-Object -First 1

    if(!$platyps -or $platyps.Version -lt [version]'1.0.3') {
        throw 'PlatyPS module is not installed. Please install it from the PowerShell Gallery. Run the following command:
         `Install-PSResource -Name Microsoft.PowerShell.PlatyPS -Repository PSGallery`'
    }
}

# Reads the command help from the markdown files in docs/<ModuleName> into $ModuleData.CommandHelp,
# skipping commands with 'status: obsolete'. Runs before BuildPSM, which needs the documented commands.
function ImportCommandHelp ($ModuleData)
{
    AssertPlatyPSModule
    $helpFileName = "$($ModuleData.ModuleName)-Help.xml"
    $mdFiles = Get-ChildItem -Path $ModuleData.DocsFolder -Filter '*.md' -File

    [array]$commandHelp =
        Measure-PlatyPSMarkdown $mdFiles.FullName
        | Where-Object { $_.FileType -match 'CommandHelp' -and $_.Metadata.status -ne 'obsolete' }
        | Import-MarkdownCommandHelp -Path { $_.FilePath }

    if(!$commandHelp) {
        throw "No command help found in the markdown files of '$($ModuleData.DocsFolder)'."
    }
    $wrongHeader = $commandHelp.Where({ $_.Metadata['external help file'] -cne $helpFileName })
    if($wrongHeader) {
        throw "The 'external help file' header must be '$helpFileName' (case sensitive) in the help of: $($wrongHeader.Title -join ', ')"
    }

    Write-Build "  Found markdown help for $($commandHelp.Count) commands"
    $ModuleData.CommandHelp = $commandHelp
}

# Writes <ModuleName>-Help.xml (MAML) from $ModuleData.CommandHelp into the module output folder.
function BuildHelpFile ($ModuleData)
{
    $helpFile = Join-Path $ModuleData.OutputFolder "$($ModuleData.ModuleName)-Help.xml"
    Write-Build "Building Help File: '$(Split-Path $helpFile -Leaf)'..."

    # Relative links (to other markdown files) work in the docs, but make 'Get-Help -Full' fail
    foreach($link in $ModuleData.CommandHelp.RelatedLinks) {
        if(![uri]::IsWellFormedUriString($link.Uri, [UriKind]::Absolute)) {
            $link.Uri = ''
        }
    }

    # PlatyPS creates the <Module Name> folder inside the given folder
    $null = $ModuleData.CommandHelp | Export-MamlCommandHelp -OutputFolder (Split-Path $ModuleData.OutputFolder) -Force

    if(!(Test-Path $helpFile -PathType Leaf)) {
        throw "Help file '$helpFile' was not generated. Check the 'Module Name' header of the markdown files."
    }
}