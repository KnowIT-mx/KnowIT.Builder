# Error handling in public functions

Status: **open**. Diagnosis done on 2026-12-16; no fix applied yet.

## Goal

The pattern used by every public function of KnowIT.Builder and of the modules it generates aims to make script functions behave, as much as possible, like cmdlets compiled in C#:

```powershell
function Get-KnowITData {
    [CmdletBinding()]
    param()

    try {
        Update-CallerPreference $PSCmdlet
        # ...
    }
    catch {
        $PSCmdlet.WriteError($_)
    }
}
```

`Update-CallerPreference` lives in `src/private/KnowIT.ModuleHelpers.ps1`, and an identical copy in `src/template/src/private/` goes into every generated module. It does two things:

- It copies the caller's preference variables (`$VerbosePreference`, `$DebugPreference`, `$WhatIfPreference`...) into the function scope. A module function does not see them otherwise, because it runs in the module's session state. Common parameters passed explicitly take precedence.
- It sets `$ErrorActionPreference = 'Stop'` inside the function, unless `-ErrorAction` was passed, so that any failed statement ends the function.

The `catch` block then reports the failure once, as an error of the function.

## What a compiled cmdlet does

- Internal failures end the cmdlet's processing, whatever `-ErrorAction` says.
- An error written with `WriteError` is **non-terminating**. What happens next depends on the caller: its `-ErrorAction` or, without it, its `$ErrorActionPreference`.

## Diagnosis

A test module compared the compiled cmdlet `Get-Item`, the current pattern (`Get-Current`), and two variants (`Get-Fixed`, `Get-Fixed2`, described in [Possible fixes](#possible-fixes)). Each one was called with a path that does not exist, in a fresh process, on PowerShell 7.7.1 and on Windows PowerShell 5.1.26100. Both versions gave the same results.

"Terminating" means the caller's `try`/`catch` caught the error. "Continues" means the caller went on to its next statement.

| Case | `Get-Item` (compiled) | Current pattern | Fix A | Fix B |
| --- | --- | --- | --- | --- |
| Default (`Continue`) | Continues | **Terminating** | Continues | Continues |
| Caller `$ErrorActionPreference = 'SilentlyContinue'` | Continues, silent | **Terminating** | Continues, silent | Continues, silent |
| `-ErrorAction SilentlyContinue` | Continues, silent; processing stopped | Continues, but **the function kept running after the failed statement** | Same as current | Continues, silent; processing stopped |
| `-ErrorAction Stop` | Terminating | Terminating | Terminating | Terminating |
| Caller `$ErrorActionPreference = 'Stop'` | Terminating | Terminating | Terminating | Terminating |

The same behavior was confirmed with the built KnowIT.Builder: `Get-KnowITModuleInfo C:\no\such\folder` stops a script that runs with the default preference, while `Get-Item` on the same path does not.

### Causes

1. **Terminating by default.** When `-ErrorAction` is not bound, `$PSCmdlet.WriteError()` decides with the `$ErrorActionPreference` visible where it runs. Inside the function that value is the `'Stop'` set by `Update-CallerPreference`, so the error becomes an `ActionPreferenceStopException` for the caller. The caller's own preference is never consulted.
2. **Running after a failure.** When `-ErrorAction` is bound, `Update-CallerPreference` does not touch `$ErrorActionPreference`, so it keeps the bound value. With `SilentlyContinue`, statements inside the function fail silently and the function goes on, possibly with an inconsistent state. For example, `Build-KnowITModule -ErrorAction SilentlyContinue` keeps building after a failed step.

The error record itself is fine: the caller sees it as an error of the function (`Get-KnowITModuleInfo: Cannot find path ...`).

## Possible fixes

### Fix A: report with the caller's preference

Only the `catch` block changes:

```powershell
catch {
    if(!$PSBoundParameters.ContainsKey('ErrorAction')) {
        $ErrorActionPreference = $PSCmdlet.GetVariableValue('ErrorActionPreference')
    }
    $PSCmdlet.WriteError($_)
}
```

`$PSCmdlet.GetVariableValue()` reads the variable from the caller's session state, which is the same mechanism `Update-CallerPreference` already uses for the other preferences. This fixes cause 1, but not cause 2.

### Fix B: always stop inside, report with the caller's preference

Fix A, plus `'Stop'` inside the function even when `-ErrorAction` is bound:

```powershell
try {
    Update-CallerPreference $PSCmdlet
    $ErrorActionPreference = 'Stop'
    # ...
}
catch {
    if(!$PSBoundParameters.ContainsKey('ErrorAction')) {
        $ErrorActionPreference = $PSCmdlet.GetVariableValue('ErrorActionPreference')
    }
    $PSCmdlet.WriteError($_)
}
```

When `-ErrorAction` is bound, `WriteError` uses the bound value and not the variable, so the error still honors the parameter. Fix B matched `Get-Item` in all the tested cases, on both PowerShell versions.

### Where to put it

Repeating these lines in every function is error prone. Two places would keep the public pattern as it is today, or close to it:

1. **Inside `Update-CallerPreference`.** It sets `ErrorActionPreference` to `'Stop'` always, even when `-ErrorAction` is bound (cause 2), and saves the caller's value in a variable of the function scope (for example `$CallerErrorActionPreference`). The `catch` block still needs one line to restore that value before `WriteError`.
2. **A new helper for the `catch` block,** for example `Write-CallerError $PSCmdlet $_` in `KnowIT.ModuleHelpers.ps1`. It would restore the caller's preference when `-ErrorAction` is not bound and call `WriteError`. Together with point 1, the pattern becomes `catch { Write-CallerError $PSCmdlet $_ }`. **Not tested yet:** it must be confirmed that `WriteError` called from the helper uses the preference the helper sets.

### Alternative: make the behavior explicit instead

If public functions should stop the caller on failure, as they do today by default, the pattern could say so with `$PSCmdlet.ThrowTerminatingError($_)`. That behaves like a compiled cmdlet that throws a terminating error: `-ErrorAction` does not turn it into a non-terminating one, and the caller handles it with `try`/`catch`. It is simpler, but it gives up the non-terminating behavior that the current pattern aims for. **Not tested yet** with the cases of the table.

## Impact of a change

- Every public function of KnowIT.Builder and of every generated module uses the pattern. Generated modules get a fix only when someone copies the new `KnowIT.ModuleHelpers.ps1` (and, for fix B or a new helper, updates their `catch` blocks).
- Scripts that rely on today's behavior, a failure stopping the script without `-ErrorAction Stop`, would continue after an error. `build.ps1` and `dev-build.ps1` set `$ErrorActionPreference = 'Stop'`, so they keep stopping. The template's `dev-build.ps1` does not set it.
- `KnowIT.ModuleHelpers.ps1` must stay compatible with Windows PowerShell 5.1. Both fixes were tested there.

## Reproduction

Save the module as `ErrFix/ErrFix.psm1`. Each variant below puts the code of the fix in `Get-Fixed`; the content of `KnowIT.ModuleHelpers.ps1` goes first:

```powershell
# <content of src/private/KnowIT.ModuleHelpers.ps1>

function Get-Current {
    [CmdletBinding()] param([string]$Path)
    try { Update-CallerPreference $PSCmdlet; Get-Item $Path; 'not reached' }
    catch { $PSCmdlet.WriteError($_) }
}

function Get-Fixed {
    [CmdletBinding()] param([string]$Path)
    try {
        Update-CallerPreference $PSCmdlet
        $ErrorActionPreference = 'Stop'   # fix B only
        Get-Item $Path; 'not reached'
    }
    catch {
        if(!$PSBoundParameters.ContainsKey('ErrorAction')) {
            $ErrorActionPreference = $PSCmdlet.GetVariableValue('ErrorActionPreference')
        }
        $PSCmdlet.WriteError($_)
    }
}
```

Test script, run with `pwsh -NoProfile -File test.ps1 <path to ErrFix>` and with `powershell.exe -NoProfile -File ...`:

```powershell
Import-Module $args[0] -Force
$missing = 'C:\no\such\folder'
function Show($label, [scriptblock]$code) {
    $Error.Clear()
    $r = try { $out = & $code 2>$null; "continued$(if($out){" (output: $out)"})" } catch { 'TERMINATING' }
    '{0,-40} -> {1}; errors: {2}' -f $label, $r, $Error.Count
}
foreach($cmd in 'Get-Item', 'Get-Current', 'Get-Fixed') {
    Show "$cmd default"              { & $cmd $missing }
    Show "$cmd -EA SilentlyContinue" { & $cmd $missing -ErrorAction SilentlyContinue }
    Show "$cmd -EA Stop"             { & $cmd $missing -ErrorAction Stop }
    Show "$cmd caller EAP=Stop"      { $ErrorActionPreference = 'Stop'; & $cmd $missing }
    Show "$cmd caller EAP=Silently"  { $ErrorActionPreference = 'SilentlyContinue'; & $cmd $missing }
}
```

An output of `(output: not reached)` means the function kept running after the failed statement.

## Open questions

- Should public functions write non-terminating errors, like most compiled cmdlets (fix B), or stop the caller always (`ThrowTerminatingError`)?
- Should the fix live in `Update-CallerPreference`, in a new `catch` helper, or in the function template?
- How do existing generated modules get the new `KnowIT.ModuleHelpers.ps1`?
