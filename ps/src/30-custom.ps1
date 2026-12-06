
#region Acciones a medida / Custom actions
# The catalog's CustomAction steps are C# code; these are the same steps for PowerShell. The generator refuses to
# build the script if a tweak with a CustomAction has no entry here.

$script:UltimatePlan = 'b6a1d7e2-3c4f-4a5b-9e8d-7f6a5b4c3d2e'
$script:GuidRx = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'

function Get-ActiveScheme {
    $r = Invoke-Exe 'powercfg' '/getactivescheme' 30
    if ($r.Out -match $script:GuidRx) { return $Matches[0].ToLowerInvariant() }
    ''
}
function Invoke-OrThrow([string]$file, [string]$arguments, [int]$timeoutSec = 120, [int[]]$okCodes = @(0)) {
    $r = Invoke-Exe $file $arguments $timeoutSec
    if ($okCodes -notcontains $r.Code) { throw ("$file ${arguments}: " + ($r.Err + ' ' + $r.Out).Trim()) }
    $r
}

# A setting of the active power plan (AC), read back from "powercfg /query" so undo restores the exact value.
function Get-PowerSettingSpec([string]$tweakId) {
    $d = $script:TweakById[$tweakId].actions[0].desc[1]
    $p = $d -split '\s+'   # powercfg /setacvalueindex SCHEME_CURRENT <subgroup> <setting> <value>
    @{ Sub = $p[3]; Setting = $p[4]; Value = [int]$p[5] }
}
function Get-PowerSettingValue($spec) {
    $r = Invoke-Exe 'powercfg' "/query SCHEME_CURRENT $($spec.Sub) $($spec.Setting)" 30
    if (-not $r.Ok) { return $null }
    # The last two hex numbers are the current AC and DC values, whatever the language of Windows.
    $m = [regex]::Matches($r.Out, '0x([0-9a-fA-F]{8})')
    if ($m.Count -lt 2) { return $null }
    [Convert]::ToInt32($m[$m.Count - 2].Groups[1].Value, 16)
}
function Set-PowerSettingValue($spec, [int]$v) {
    Invoke-OrThrow 'powercfg' "/setacvalueindex SCHEME_CURRENT $($spec.Sub) $($spec.Setting) $v" | Out-Null
    Invoke-Exe 'powercfg' '/setactive SCHEME_CURRENT' 30 | Out-Null
}

function Test-OneDriveInstalled {
    (Test-Path "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe") -or (Test-Path "$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe") -or
    (${env:ProgramFiles(x86)} -and (Test-Path "${env:ProgramFiles(x86)}\Microsoft OneDrive\OneDrive.exe"))
}

$script:Custom = @{
    'power.ultimate' = @{
        Detect = { if ((Get-ActiveScheme) -eq $script:UltimatePlan) { 'Applied' } else { 'NotApplied' } }
        Capture = { Get-ActiveScheme }
        Apply = {
            if ((Invoke-Exe 'powercfg' '/list' 30).Out -notmatch $script:UltimatePlan) {
                $r = Invoke-Exe 'powercfg' "-duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 $($script:UltimatePlan)" 60
                if (-not $r.Ok) { $r = Invoke-Exe 'powercfg' "-duplicatescheme 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c $($script:UltimatePlan)" 60 }
                if (-not $r.Ok) { throw "powercfg -duplicatescheme: $($r.Out)$($r.Err)" }
            }
            Invoke-OrThrow 'powercfg' "/setactive $($script:UltimatePlan)" | Out-Null
        }
        Revert = {
            param($previous)
            # Windows refuses to delete the active plan, so leave ours first; Balanced if the old one is gone.
            $ok = $false
            if ($previous) { $ok = (Invoke-Exe 'powercfg' "/setactive $previous" 30).Ok }
            if (-not $ok) { Invoke-OrThrow 'powercfg' '/setactive 381b4222-f694-41f0-9685-ff5bb260df2e' | Out-Null }
            if ((Invoke-Exe 'powercfg' '/list' 30).Out -match $script:UltimatePlan) { Invoke-OrThrow 'powercfg' "/delete $($script:UltimatePlan)" | Out-Null }
        }
    }
    'power.hibernate' = @{
        Detect = { $v = Get-RegValue 'HKLM' 'SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'; if ($v -and [int64]$v.Data -eq 0) { 'Applied' } else { 'NotApplied' } }
        Capture = { 'on' }
        Apply = { Invoke-OrThrow 'powercfg' '/hibernate off' | Out-Null }
        Revert = { param($old) Invoke-OrThrow 'powercfg' '/hibernate on' | Out-Null }
    }
    'power.usbSuspend' = @{
        Detect = { $s = Get-PowerSettingSpec 'power.usbSuspend'; $v = Get-PowerSettingValue $s; if ($null -eq $v) { 'NA' } elseif ($v -eq $s.Value) { 'Applied' } else { 'NotApplied' } }
        Capture = { [string](Get-PowerSettingValue (Get-PowerSettingSpec 'power.usbSuspend')) }
        Apply = { $s = Get-PowerSettingSpec 'power.usbSuspend'; Set-PowerSettingValue $s $s.Value }
        Revert = { param($old) if ("$old" -match '^\d+$') { Set-PowerSettingValue (Get-PowerSettingSpec 'power.usbSuspend') ([int]$old) } }
    }
    'power.pcieAspm' = @{
        Detect = { $s = Get-PowerSettingSpec 'power.pcieAspm'; $v = Get-PowerSettingValue $s; if ($null -eq $v) { 'NA' } elseif ($v -eq $s.Value) { 'Applied' } else { 'NotApplied' } }
        Capture = { [string](Get-PowerSettingValue (Get-PowerSettingSpec 'power.pcieAspm')) }
        Apply = { $s = Get-PowerSettingSpec 'power.pcieAspm'; Set-PowerSettingValue $s $s.Value }
        Revert = { param($old) if ("$old" -match '^\d+$') { Set-PowerSettingValue (Get-PowerSettingSpec 'power.pcieAspm') ([int]$old) } }
    }
    'power.screenOffAc' = @{
        Detect = { $s = Get-PowerSettingSpec 'power.screenOffAc'; $v = Get-PowerSettingValue $s; if ($null -eq $v) { 'NA' } elseif ($v -eq $s.Value) { 'Applied' } else { 'NotApplied' } }
        Capture = { [string](Get-PowerSettingValue (Get-PowerSettingSpec 'power.screenOffAc')) }
        Apply = { $s = Get-PowerSettingSpec 'power.screenOffAc'; Set-PowerSettingValue $s $s.Value }
        Revert = { param($old) if ("$old" -match '^\d+$') { Set-PowerSettingValue (Get-PowerSettingSpec 'power.screenOffAc') ([int]$old) } }
    }
    'power.sleepAc' = @{
        Detect = { $s = Get-PowerSettingSpec 'power.sleepAc'; $v = Get-PowerSettingValue $s; if ($null -eq $v) { 'NA' } elseif ($v -eq $s.Value) { 'Applied' } else { 'NotApplied' } }
        Capture = { [string](Get-PowerSettingValue (Get-PowerSettingSpec 'power.sleepAc')) }
        Apply = { $s = Get-PowerSettingSpec 'power.sleepAc'; Set-PowerSettingValue $s $s.Value }
        Revert = { param($old) if ("$old" -match '^\d+$') { Set-PowerSettingValue (Get-PowerSettingSpec 'power.sleepAc') ([int]$old) } }
    }
    'security.vmPlatform' = @{
        Detect = {
            if ((Get-RegNames 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Lxss' -SubKeys).Count -gt 0) { return 'NA' }
            $r = Invoke-Exe 'dism.exe' '/online /get-featureinfo /featurename:VirtualMachinePlatform /english' 120
            if (-not $r.Ok) { return 'NA' }
            if ($r.Out -match 'State\s*:\s*Disabled') { 'Applied' } else { 'NotApplied' }
        }
        Capture = { 'Enabled' }
        # DISM returns 3010 when it worked and needs a restart.
        Apply = { Invoke-OrThrow 'dism.exe' '/online /disable-feature /featurename:VirtualMachinePlatform /norestart' 600 @(0, 3010) | Out-Null }
        Revert = { param($old) Invoke-OrThrow 'dism.exe' '/online /enable-feature /featurename:VirtualMachinePlatform /all /norestart' 600 @(0, 3010) | Out-Null }
    }
    'app.onedrive' = @{
        Detect = { if (Test-OneDriveInstalled) { 'NotApplied' } else { 'Applied' } }
        Apply = {
            Invoke-Exe 'taskkill' '/f /im OneDrive.exe' 15 | Out-Null
            $setup = @("$env:SystemRoot\System32\OneDriveSetup.exe", "$env:SystemRoot\SysWOW64\OneDriveSetup.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
            if (-not $setup) { $setup = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\OneDrive" -Filter OneDriveSetup.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName }
            if (-not $setup) { throw 'OneDriveSetup.exe not found' }
            Invoke-OrThrow $setup '/uninstall' 300 | Out-Null
            # The uninstaller can finish removing files a moment after it exits.
            for ($i = 0; $i -lt 30 -and (Test-OneDriveInstalled); $i++) { Start-Sleep -Milliseconds 500 }
            if (Test-OneDriveInstalled) { throw 'OneDrive is still installed after OneDriveSetup.exe /uninstall' }
        }
    }
}

function Get-CustomHandler([string]$id) {
    $h = $script:Custom[$id]
    if (-not $h) { throw "No PowerShell handler for $id" }
    $h
}
#endregion
