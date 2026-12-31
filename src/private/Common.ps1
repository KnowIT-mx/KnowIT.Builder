function NewBuildDirectory ([string]$Path)
{
    if(Test-Path $Path) {
        $null = Remove-Item $Path -Recurse -Force
    }
    New-Item $Path -ItemType Directory -Force
}

function ReadTextFile ([string]$Path)
{
    $bytes = [IO.File]::ReadAllBytes($Path)
    $bom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
    $text = [IO.File]::ReadAllText($Path).Replace("`r`n", "`n")
    return @{ Text = $text; Bom = $bom }
}

function IsGitRepository ([string]$ProjectFolder)
{
    # PATH can list git more than once (two installations, a repeated folder, /usr/bin and /bin on Linux): calling the array would run 'git git'
    $git = Get-Command git -CommandType Application -ErrorAction Ignore | Select-Object -First 1
    if(!$git) {
        return $false
    }
    $null = & $git -C $ProjectFolder rev-parse --is-inside-work-tree 2>&1
    return $LASTEXITCODE -eq 0
}

function AssertCleanGitTree ([string]$ProjectFolder)
{
    $status = & git -C $ProjectFolder status --porcelain
    if($status) {
        throw "The Git working tree has uncommitted changes. Commit or stash them first, so the update can be reviewed in the diff:`n$($status -join "`n")"
    }
}