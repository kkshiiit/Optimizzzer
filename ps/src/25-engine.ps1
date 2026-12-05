
#region Acciones / Actions
# Same semantics as src/Optimizzzer.Core/Actions: Detect -> Applied | NotApplied | NA; Snapshot keeps what undo needs;
# Revert removes only what was written, and a created key only while it stays empty.

function Get-DxSettings {
    $v = Get-RegValue 'HKCU' 'Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings'
    $map = [ordered]@{}
    if ($v) { foreach ($p in ($v.Data -split ';')) { $kv = $p -split '=', 2; if ($kv.Count -eq 2 -and $kv[0].Trim()) { $map[$kv[0].Trim()] = $kv[1].Trim() } } }
    $map
}
function Set-DxSetting([string]$key, $value) {
    $map = Get-DxSettings
    if ($null -eq $value) { $map.Remove($key) } else { $map[$key] = [string]$value }
    $text = (@($map.Keys | ForEach-Object { $_ + '=' + $map[$_] + ';' }) -join '')
    if ($text.Length -eq 0) { Remove-RegValue 'HKCU' 'Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings' }
    else { Set-RegValue 'HKCU' 'Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings' 'String' $text }
}

# The pin-version action is a registry write whose value is this PC's version (for example 24H2).
function Resolve-Action($a) {
    if ($a.k -eq 'pinver') {
        return [pscustomobject]@{ k = 'reg'; hive = 'HKLM'; path = $a.path; name = 'TargetReleaseVersionInfo'; kind = 'String'; value = $script:Pc.DisplayVersion; desc = $a.desc }
    }
    $a
}

function Get-ActionState($t, $a) {
    if ($a.os -and -not ($a.os -band $(if ($script:Pc.IsWin11) { 2 } else { 1 }))) { return 'NA' }
    if ($a.k -eq 'pinver' -and -not $script:Pc.DisplayVersion) { return 'NA' }
    $a = Resolve-Action $a
    switch ($a.k) {
        'reg' {
            $cur = Get-RegValue $a.hive $a.path $a.name
            $applied = if ($null -eq $a.kind) { $null -eq $cur } else { $cur -and $cur.Kind -eq $a.kind -and $cur.Data -eq $a.value }
            if ($applied) { return 'Applied' }
            if (Test-RegWritable $a.hive $a.path) { return 'NotApplied' } else { return 'NA' }
        }
        'delkey' { if (Test-RegKey $a.hive $a.path) { return 'NotApplied' } else { return 'Applied' } }
        'newkey' { if (Test-RegKey $a.hive $a.path) { return 'Applied' } else { return 'NotApplied' } }
        'svc' { $m = Get-SvcMode $a.name; if ($null -eq $m) { return 'NA' } elseif ($m -eq $a.mode) { return 'Applied' } else { return 'NotApplied' } }
        'task' { $e = Get-TaskEnabled $a.path; if ($null -eq $e) { return 'NA' } elseif ($e -eq [bool]$a.enabled) { return 'Applied' } else { return 'NotApplied' } }
        'appx' { if ((Get-AppxNames).ContainsKey($a.name)) { return 'NotApplied' } else { return 'Applied' } }
        'spi' { $v = Get-Spi $a.get; if ($null -eq $v) { return 'NA' } elseif ($v -eq [int]$a.value) { return 'Applied' } else { return 'NotApplied' } }
        'dx' { $m = Get-DxSettings; if ($m.Contains($a.key) -and $m[$a.key] -eq $a.value) { return 'Applied' } else { return 'NotApplied' } }
        'custom' { return (& (Get-CustomHandler $t.id).Detect) }
    }
    throw "Unknown action kind $($a.k)"
}

function Get-ActionSnapshot($t, $a) {
    $a = Resolve-Action $a
    switch ($a.k) {
        'reg' {
            $cur = Get-RegValue $a.hive $a.path $a.name
            $created = if ($null -eq $a.kind) { $null } else { Get-FirstMissingKey $a.hive $a.path }
            return @{ kind = 'reg'; existed = ($null -ne $cur); valueKind = $(if ($cur) { $cur.Kind }); data = $(if ($cur) { $cur.Data }); createdKey = $created }
        }
        'delkey' {
            $ex = Test-RegKey $a.hive $a.path
            return @{ kind = 'regkey'; existed = $ex; tree = $(if ($ex) { Export-RegTree $a.hive $a.path ($a.path.Split('\')[-1]) }) }
        }
        'newkey' { return @{ kind = 'regnewkey'; existed = (Test-RegKey $a.hive $a.path); createdKey = (Get-FirstMissingKey $a.hive $a.path) } }
        'svc' { $m = Get-SvcMode $a.name; return @{ kind = 'svc'; existed = ($null -ne $m); data = $m; wasRunning = ($null -ne $m -and (Test-SvcRunning $a.name)) } }
        'task' { $e = Get-TaskEnabled $a.path; return @{ kind = 'task'; existed = ($null -ne $e); data = $e } }
        'appx' { return @{ kind = 'appx'; existed = $true; data = $a.name } }
        'spi' { return @{ kind = 'spi'; existed = $true; data = (Get-Spi $a.get) } }
        'dx' { $m = Get-DxSettings; return @{ kind = 'dx'; existed = $m.Contains($a.key); data = $(if ($m.Contains($a.key)) { $m[$a.key] }) } }
        'custom' { $h = Get-CustomHandler $t.id; return @{ kind = 'custom'; existed = $true; data = $(if ($h.Capture) { & $h.Capture }) } }
    }
}

function Invoke-ActionApply($t, $a) {
    $a = Resolve-Action $a
    switch ($a.k) {
        'reg' { if ($null -eq $a.kind) { Remove-RegValue $a.hive $a.path $a.name } else { Set-RegValue $a.hive $a.path $a.name $a.kind $a.value } }
        'delkey' { if (Test-RegKey $a.hive $a.path) { Remove-RegKeyTree $a.hive $a.path } }
        'newkey' { New-RegKey $a.hive $a.path }
        'svc' { if ($null -ne (Get-SvcMode $a.name)) { Set-SvcMode $a.name $a.mode; if ($a.mode -eq 'Disabled') { Stop-Svc $a.name } } }
        'task' { if ($null -ne (Get-TaskEnabled $a.path)) { Set-TaskEnabled $a.path ([bool]$a.enabled) } }
        'appx' { Remove-AppxByName $a.name }
        'spi' { Set-Spi $a.set ([bool]$a.ui) ([int]$a.value) }
        'dx' { Set-DxSetting $a.key $a.value }
        'custom' { & (Get-CustomHandler $t.id).Apply }
    }
}

function Invoke-ActionRevert($t, $a, $s) {
    $a = Resolve-Action $a
    switch ($a.k) {
        'reg' {
            if ($s.existed) { Set-RegValue $a.hive $a.path $a.name $s.valueKind $s.data }
            else { Remove-RegValue $a.hive $a.path $a.name; Remove-EmptyKeys $a.hive $a.path $s.createdKey }
        }
        'delkey' { if ($s.existed -and $s.tree) { Import-RegTree $a.hive $a.path $s.tree } }
        'newkey' { if (-not $s.existed) { Remove-EmptyKeys $a.hive $a.path $s.createdKey } }
        'svc' {
            if (-not $s.existed -or $null -eq (Get-SvcMode $a.name)) { return }
            Set-SvcMode $a.name $s.data
            # Disabling stopped it; undo brings it back to work right away instead of after a restart.
            if ($s.wasRunning -and $s.data -ne 'Disabled') { Start-Svc $a.name }
        }
        'task' { if ($s.existed -and $null -ne (Get-TaskEnabled $a.path)) { Set-TaskEnabled $a.path ([bool]$s.data) } }
        'spi' { if ($null -ne $s.data) { Set-Spi $a.set ([bool]$a.ui) ([int]$s.data) } }
        'dx' { Set-DxSetting $a.key $(if ($s.existed) { $s.data } else { $null }) }
        'custom' { $h = Get-CustomHandler $t.id; if ($h.Revert) { & $h.Revert $s.data } }
    }
}
#endregion

#region Ajustes / Tweaks
function Test-TweakApplicable($t) {
    $os = if ($script:Pc.IsWin11) { 2 } else { 1 }
    if (-not ($t.os -band $os)) { return $false }
    if ($script:Pc.Build -lt $t.minBuild) { return $false }
    if ($t.maxBuild -gt 0 -and $script:Pc.Build -gt $t.maxBuild) { return $false }
    Test-Mask $t.hw $script:HwIndex
}

# Applied | NotApplied | Partial | NA | Unknown
function Get-TweakStatus($t) {
    if (-not (Test-TweakApplicable $t)) { return 'NA' }
    $applied = 0; $not = 0
    foreach ($a in $t.actions) {
        $s = Get-ActionState $t $a
        if ($s -eq 'Applied') { $applied++ } elseif ($s -eq 'NotApplied') { $not++ }
    }
    if ($applied -eq 0 -and $not -eq 0) { return 'NA' }
    if ($not -eq 0) { return 'Applied' }
    if ($applied -eq 0) { 'NotApplied' } else { 'Partial' }
}

$script:Scan = $null   # tweak id -> status
function Get-StatusSafe($t) { try { Get-TweakStatus $t } catch { 'Unknown' } }
#endregion

#region Diario / Journal
function Get-Journal {
    $j = Read-JsonFile 'ps-journal.json'
    if ($null -eq $j) { return @() }
    @($j.sessions)
}
function Save-Journal($sessions) { Write-JsonFile 'ps-journal.json' @{ sessions = @($sessions) } }

function New-Session([string]$title) {
    [pscustomobject]@{
        id = (Get-Date).ToString('yyyyMMdd-HHmmss') + '-' + ([guid]::NewGuid().ToString('N').Substring(0, 4))
        started = (Get-Date).ToUniversalTime().ToString('o'); title = $title
        restorePoint = $false; restoreError = $null; entries = @()
    }
}

function Save-Session($session) {
    $all = @(Get-Journal | Where-Object { $_.id -ne $session.id }) + @($session)
    Save-Journal $all
}

function New-Entry([string]$id) {
    [pscustomobject]@{ tweak = $id; at = (Get-Date).ToUniversalTime().ToString('o'); result = ''; error = $null; reverted = $false; revertedAt = $null; actions = @() }
}

# Applies one tweak. Whatever part already ran is put back if a later step fails, so nothing stays half applied.
function Invoke-TweakApply($t) {
    $e = New-Entry $t.id
    $status = Get-StatusSafe $t
    if ($status -eq 'Unknown') { $e.result = 'Failed'; $e.error = L 'No se pudo leer el estado.' 'Could not read the state.'; return $e }
    if ($status -eq 'Applied' -or $status -eq 'NA') { $e.result = 'Skipped'; return $e }
    $done = @()
    try {
        for ($i = 0; $i -lt @($t.actions).Count; $i++) {
            $a = @($t.actions)[$i]
            if ((Get-ActionState $t $a) -ne 'NotApplied') { continue }
            $rec = [pscustomobject]@{ index = $i; desc = $a.desc[1]; snap = (Get-ActionSnapshot $t $a) }
            $e.actions += $rec
            # Recorded before Apply: an action that changes something and then fails is rolled back too.
            $done += $rec
            Invoke-ActionApply $t $a
        }
        $e.result = 'Applied'
    } catch {
        $e.error = $_.Exception.Message
        [array]::Reverse($done)
        foreach ($r in $done) { try { Invoke-ActionRevert $t @($t.actions)[$r.index] $r.snap } catch { } }
        # Windows protects some keys even from administrators: reported apart, not as a failure.
        $x = $_.Exception; $blocked = $false
        while ($x) { if ($x -is [UnauthorizedAccessException] -or $x -is [Security.SecurityException]) { $blocked = $true }; $x = $x.InnerException }
        $e.result = if ($blocked) { 'Blocked' } else { 'Failed' }; $e.reverted = $true; $e.revertedAt = (Get-Date).ToUniversalTime().ToString('o')
    }
    $e
}

function Invoke-RevertRecords($t, $records) {
    $ok = $true
    $list = @($records); [array]::Reverse($list)
    foreach ($r in $list) {
        if ($r.index -ge @($t.actions).Count) { $ok = $false; continue }
        $a = @($t.actions)[$r.index]
        # The journal names each action; if the catalog changed since, it is not guessed.
        if ($a.desc[1] -ne $r.desc -or ($a.k -eq 'appx') -or ($a.k -eq 'custom' -and -not $a.reversible)) { $ok = $false; continue }
        try { Invoke-ActionRevert $t $a $r.snap } catch { $ok = $false }
    }
    $ok
}

function Test-Reversible($t) { -not (@($t.actions) | Where-Object { $_.k -eq 'appx' -or ($_.k -eq 'custom' -and -not $_.reversible) }) }

# Manual service and task changes are journaled as pseudo tweaks "svc:<name>" and "task:<path>".
function Get-TweakForUndo([string]$id) {
    if ($script:TweakById.ContainsKey($id)) { return $script:TweakById[$id] }
    if ($id -like 'svc:*') { return [pscustomobject]@{ id = $id; actions = @([pscustomobject]@{ k = 'svc'; name = $id.Substring(4); mode = ''; desc = @('', 'manual') }) } }
    if ($id -like 'task:*') { return [pscustomobject]@{ id = $id; actions = @([pscustomobject]@{ k = 'task'; path = $id.Substring(5); enabled = $true; desc = @('', 'manual') }) } }
    $null
}

# Puts a tweak back to how it was before the first change; later entries may hold actions the first one did not touch.
function Undo-Tweak([string]$id) {
    $sessions = Get-Journal
    $open = @()
    foreach ($s in $sessions) { foreach ($e in @($s.entries)) { if ($e.tweak -eq $id -and -not $e.reverted -and $e.result -eq 'Applied') { $open += $e } } }
    $t = Get-TweakForUndo $id
    if ($open.Count -eq 0 -or -not $t) { return 'NotFound' }
    if (-not (Test-Reversible $t)) { return 'NotReversible' }
    $records = @{}
    foreach ($e in $open) { foreach ($r in @($e.actions)) { if (-not $records.ContainsKey([int]$r.index)) { $records[[int]$r.index] = $r } } }
    $ok = Invoke-RevertRecords $t @($records.Keys | Sort-Object | ForEach-Object { $records[$_] })
    if ($ok) {
        $now = (Get-Date).ToUniversalTime().ToString('o')
        foreach ($e in $open) { $e.reverted = $true; $e.revertedAt = $now }
        Save-Journal $sessions
        return 'Reverted'
    }
    'Failed'
}

function Undo-Session([string]$sessionId) {
    $sessions = Get-Journal
    $s = $sessions | Where-Object { $_.id -eq $sessionId } | Select-Object -First 1
    $res = @{ Reverted = @(); Failed = @(); NotReversible = @() }
    if (-not $s) { return $res }
    $entries = @($s.entries); [array]::Reverse($entries)
    foreach ($e in $entries) {
        if ($e.reverted -or $e.result -ne 'Applied') { continue }
        $t = Get-TweakForUndo $e.tweak
        if (-not $t) { $res.Failed += $e.tweak; continue }
        if (-not (Test-Reversible $t)) { $res.NotReversible += $e.tweak; continue }
        if (Invoke-RevertRecords $t $e.actions) { $e.reverted = $true; $e.revertedAt = (Get-Date).ToUniversalTime().ToString('o'); $res.Reverted += $e.tweak }
        else { $res.Failed += $e.tweak }
    }
    Save-Journal $sessions
    $res
}

# Tweaks applied here that Windows (usually an update) has changed back since.
function Get-Drift {
    $ids = @{}
    foreach ($s in Get-Journal) { foreach ($e in @($s.entries)) { if ($e.result -eq 'Applied' -and -not $e.reverted -and $script:TweakById.ContainsKey($e.tweak)) { $ids[$e.tweak] = $true } } }
    @($ids.Keys | Where-Object { $st = Get-StatusSafe $script:TweakById[$_]; $st -eq 'NotApplied' -or $st -eq 'Partial' } | ForEach-Object { $script:TweakById[$_] })
}

function Test-HasUndo {
    if (Test-Path -LiteralPath (Get-DataPath 'ps-dns-backup.json')) { return $true }
    if (Test-Path -LiteralPath (Get-DataPath 'ps-gamemode.json')) { return $true }
    foreach ($s in Get-Journal) { foreach ($e in @($s.entries)) { if ($e.result -eq 'Applied' -and -not $e.reverted) { return $true } } }
    $false
}
#endregion

#region Punto de restauración / Restore point
# Returns $null when created, or the reason it was not.
function New-RestorePointSafe([string]$description) {
    $key = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $prev = Get-RegValue 'HKLM' $key 'SystemRestorePointCreationFrequency'
    try {
        # Windows allows one restore point per 24 h by default; lifted for this call and put back after.
        Set-RegValue 'HKLM' $key 'SystemRestorePointCreationFrequency' 'DWord' '0'
        # Creating it takes from seconds to a minute, so it runs beside the spinner.
        $r = Invoke-Spin (L 'Creando un punto de restauración' 'Creating a restore point') {
            param($desc, $drive)
            try { Invoke-CimMethod -Namespace root/default -ClassName SystemRestore -MethodName Enable -Arguments @{ Drive = $drive } | Out-Null } catch { }
            Invoke-CimMethod -Namespace root/default -ClassName SystemRestore -MethodName CreateRestorePoint -Arguments @{ Description = $desc; RestorePointType = [uint32]12; EventType = [uint32]100 }
        } @($description, ($env:SystemDrive + '\'))
        if ($r.ReturnValue -ne 0) { return (L "Windows no lo creó (código $($r.ReturnValue)). Revisa que la Protección del sistema esté activada." "Windows did not create it (code $($r.ReturnValue)). Check that System Protection is on.") }
        return $null
    } catch {
        return $_.Exception.Message
    } finally {
        if ($prev) { Set-RegValue 'HKLM' $key 'SystemRestorePointCreationFrequency' $prev.Kind $prev.Data }
        else { Remove-RegValue 'HKLM' $key 'SystemRestorePointCreationFrequency' }
    }
}
#endregion
