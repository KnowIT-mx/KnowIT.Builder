# Error handling in public functions

Status: **resolved** on 2026-12-19 with fix B, applied through `Update-CallerPreference` and a `WriteCallerError` method (see [Solution](#solution)). Diagnosis done on 2026-12-16.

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
        $PSCmdlet.WriteCallerError($_)
    }
}
```

The `catch` block used `$PSCmdlet.WriteError($_)` until the fix; the diagnosis below describes that pattern.

`Update-CallerPreference` lives in `src/private/KnowIT.ModuleHelpers.ps1`, and an identical copy in `src/template/src/private/` goes into every generated module. It does two things:

- It copies the caller's preference variables (`$VerbosePreference`, `$DebugPreference`, `$WhatIfPreference`...) into the function scope. A module function does not see them otherwise, because it runs in the module's session state. Common parameters passed explicitly take precedence.
- It sets `$ErrorActionPreference = 'Stop'` inside the function, so that any failed statement ends the function. Before the fix it did not when `-ErrorAction` was passed.

The `catch` block then reports the failure once, as an error of the function.

## What a compiled cmdlet does

- Internal failures end the cmdlet's processing, whatever `-ErrorAction` says.
- An error written with `WriteError` is **non-terminating**. What happens next depends on the caller: its `-ErrorAction` or, without it, its `$ErrorActionPreference`.

## Diagnosis

A test module compared the compiled cmdlet `Get-Item`, the pattern before the fix (`Get-Current`), and two variants (fix A and fix B, described in [Fixes considered](#fixes-considered)). Each one was called with a path that does not exist, in a fresh process, on PowerShell 7.7.1 and on Windows PowerShell 5.1.26100. Both versions gave the same results.

"Terminating" means the caller's `try`/`catch` caught the error. "Continues" means the caller went on to its next statement.

| Case | `Get-Item` (compiled) | Pattern before the fix | Fix A | Fix B |
| --- | --- | --- | --- | --- |
| Default (`Continue`) | Continues | **Terminating** | Continues | Continues |
| Caller `$ErrorActionPreference = 'SilentlyContinue'` | Continues, silent | **Terminating** | Continues, silent | Continues, silent |
| `-ErrorAction SilentlyContinue` | Continues, silent; processing stopped | Continues, but **the function kept running after the failed statement** | Same as before the fix | Continues, silent; processing stopped |
| `-ErrorAction Stop` | Terminating | Terminating | Terminating | Terminating |
| Caller `$ErrorActionPreference = 'Stop'` | Terminating | Terminating | Terminating | Terminating |

The same behavior was confirmed with the built KnowIT.Builder: `Get-KnowITModuleInfo C:\no\such\folder` stopped a script that ran with the default preference, while `Get-Item` on the same path did not. After the fix it does not stop it either.

### Causes

1. **Terminating by default.** When `-ErrorAction` is not bound, `$PSCmdlet.WriteError()` decides with the `$ErrorActionPreference` visible where it runs. Inside the function that value is the `'Stop'` set by `Update-CallerPreference`, so the error becomes an `ActionPreferenceStopException` for the caller. The caller's own preference is never consulted.
2. **Running after a failure.** When `-ErrorAction` is bound, `Update-CallerPreference` does not touch `$ErrorActionPreference`, so it keeps the bound value. With `SilentlyContinue`, statements inside the function fail silently and the function goes on, possibly with an inconsistent state. For example, `Build-KnowITModule -ErrorAction SilentlyContinue` keeps building after a failed step.

The error record itself is fine: the caller sees it as an error of the function (`Get-KnowITModuleInfo: Cannot find path ...`).

## Solution

Fix B, without repeating lines in every function:

1. `Update-CallerPreference` always sets `$ErrorActionPreference = 'Stop'` in the function, even when `-ErrorAction` is bound (cause 2).
2. It also saves the caller's `ErrorActionPreference` (or the global one with `-Skip ErrorAction`) in a `CallerErrorActionPreference` note property of `$PSCmdlet`, and adds a `WriteCallerError` script method to it. The method sets `$ErrorActionPreference` to that value in its own scope and calls `WriteError` (cause 1). When `-ErrorAction` is bound, `WriteError` uses the parameter and ignores the variable, so the method does not need to check it. `Add-Member -Force` lets a function call `Update-CallerPreference` more than once.
3. The `catch` block of every public function, and of `_function.template`, becomes `$PSCmdlet.WriteCallerError($_)`.

`WriteError` called from the script method uses the preference that the method sets: this was the open question of the helper option, and the tests confirm it on PowerShell 7 and 5.1.

### Results

`tests/Private/Update-CallerPreference.Tests.ps1` checks every case of the [diagnosis](#diagnosis) table against the behavior of `Get-Item`, plus `-ErrorAction Ignore`, `-ErrorAction` against the caller's preference, `-Skip ErrorAction` and nested public functions (one error, from the outer function). All of them pass on PowerShell 7 and on Windows PowerShell 5.1.

Known difference: in `$Error`, the record of a reported failure is the original one (attributed to the internal statement, for example `Get-Item`), because `WriteError` does not add again a record that is already at the top of `$Error`. The error that the caller sees in the error stream is attributed to the function. This was already the case before the fix.

## Fixes considered

- **Fix A**: only the `catch` block restores the caller's preference before `WriteError`. It fixed cause 1 but not cause 2.
- **Fix B**: fix A plus `'Stop'` inside the function even when `-ErrorAction` is bound. It matched `Get-Item` in every case. This is the one applied, in `Update-CallerPreference` and `WriteCallerError` instead of lines repeated in every function.
- **`$PSCmdlet.ThrowTerminatingError($_)`**: always stops the caller, like a compiled cmdlet that throws a terminating error. Rejected as the default pattern because it gives up the non-terminating errors of compiled cmdlets; it is still the right call for a failure that must always stop the caller.

## Impact

- Scripts that relied on the old behavior, a failure stopping the script without `-ErrorAction Stop`, now continue after the error, as with a compiled cmdlet. `build.ps1` and `dev-build.ps1` set `$ErrorActionPreference = 'Stop'`, so they keep stopping. The template's `dev-build.ps1` does not set it.
- With `-ErrorAction SilentlyContinue` or `Ignore`, a function now stops at the first failed statement instead of going on.
- Existing generated modules get the fix only when they take the new `KnowIT.ModuleHelpers.ps1` **and** change their `catch` blocks to `$PSCmdlet.WriteCallerError($_)`. A module that updates only the helper keeps the old behavior by default (`WriteError` with `'Stop'`), and now also stops with `-ErrorAction SilentlyContinue`. A module that changes the `catch` blocks without the new helper fails, because the method does not exist.
