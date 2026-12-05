
#region Análisis / Scan
function Invoke-Scan([switch]$Force) {
    if ($script:Scan -and -not $Force) { return }
    $script:TaskCache = $null; $script:AppxCache = $null
    Show-Header (L 'Analizando tu equipo' 'Analysing your PC')
    Write-Dim (L '  Se lee el estado de cada ajuste. No se cambia nada.' '  Reading the state of every tweak. Nothing is changed.')
    Write-Host ''
    try {
        $names = Invoke-Spin (L 'Leyendo las apps de la Store' 'Reading Store apps') {
            param($ps)
            & $ps -NoProfile -NonInteractive -Command "`$ProgressPreference='SilentlyContinue'; Get-AppxPackage -AllUsers | ForEach-Object { `$_.Name }" 2>$null
        } @("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe")
        $script:AppxCache = @{}
        foreach ($n in @($names)) { if ("$n".Trim()) { $script:AppxCache["$n".Trim()] = $true } }
        if ($script:AppxCache.Count -eq 0) { $script:AppxCache = $null }
    } catch { $script:AppxCache = $null }
    [void](Get-TaskMap)
    $script:Scan = @{}
    $all = @($script:D.tweaks); $n = 0
    foreach ($t in $all) {
        $n++; Write-Step $n $all.Count (TX $t.title)
        $script:Scan[$t.id] = Get-StatusSafe $t
    }
    Clear-SpinLine
}

function Get-StatusMark([string]$s) {
    switch ($s) {
        'Applied' { @{ T = (L '[hecho]    ' '[done]     '); C = 'Green' } }
        'Partial' { @{ T = (L '[a medias] ' '[partial]  '); C = 'Yellow' } }
        'NotApplied' { @{ T = (L '[pendiente]' '[pending]  '); C = 'Gray' } }
        'NA' { @{ T = (L '[no aplica]' '[n/a]      '); C = 'DarkGray' } }
        default { @{ T = (L '[sin leer] ' '[unknown]  '); C = 'DarkYellow' } }
    }
}

# Applies a list of tweaks with a restore point first, step by step, and says how it went.
function Invoke-ApplyList($tweaks, [string]$title) {
    $tweaks = @($tweaks)
    if ($tweaks.Count -eq 0) { Write-Ok (L 'No queda nada por aplicar: todo está hecho.' 'Nothing left to apply: everything is done.'); return }
    $session = New-Session $title
    Write-Host ''
    $err = New-RestorePointSafe ("Optimizzzer: " + $title)
    $session.restorePoint = ($null -eq $err); $session.restoreError = $err
    if ($err) { Write-Warn ((L 'Sin punto de restauración: ' 'No restore point: ') + $err) } else { Write-Ok (L 'Punto de restauración creado.' 'Restore point created.') }
    Save-Session $session
    $n = 0
    foreach ($t in $tweaks) {
        $n++; Write-Step $n $tweaks.Count (TX $t.title)
        $e = Invoke-TweakApply $t
        $session.entries += $e
        Save-Session $session
        if ($script:Scan) { $script:Scan[$t.id] = Get-StatusSafe $t }
    }
    Clear-SpinLine
    $ok = @($session.entries | Where-Object { $_.result -eq 'Applied' })
    $bad = @($session.entries | Where-Object { $_.result -eq 'Failed' })
    $locked = @($session.entries | Where-Object { $_.result -eq 'Blocked' })
    Write-Host ''
    if ($ok.Count) { Write-Ok ((L 'Listo: ' 'Done: ') + $ok.Count + (L ' cambios aplicados.' ' changes applied.')) }
    foreach ($b in $locked) { Write-Warn ((TX $script:TweakById[$b.tweak].title) + (L ': Windows protege este ajuste; no se cambió nada.' ': Windows protects this setting; nothing was changed.')) }
    foreach ($b in $bad) { Write-Fail ((TX $script:TweakById[$b.tweak].title) + ': ' + $b.error + (L ' (se dejó como estaba)' ' (left as it was)')) }
    if ($bad.Count) { Write-Dim (L '  Lo que falló se puede reintentar más tarde desde Personalizar.' '  What failed can be retried later from Customize.') }
    $restart = @($ok | ForEach-Object { $script:TweakById[$_.tweak].restart } | Sort-Object -Unique)
    if ($restart -contains 'Reboot') { Write-Warn (L 'Reinicia el equipo para que todo haga efecto.' 'Restart the PC for everything to take effect.') }
    elseif ($restart -contains 'SignOut') { Write-Warn (L 'Cierra sesión y vuelve a entrar para verlo todo.' 'Sign out and back in to see everything.') }
    elseif ($restart -contains 'Explorer' -and $script:Interactive) {
        if (Confirm-Action (L 'Algunos cambios se ven al reiniciar el Explorador. ¿Reiniciarlo ahora?' 'Some changes show after restarting Explorer. Restart it now?')) {
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 800
            if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process "$env:SystemRoot\explorer.exe" }
            Write-Ok (L 'Explorador reiniciado.' 'Explorer restarted.')
        }
    }
    Write-Dim (L '  Para deshacer: menú principal > Historial y deshacer.' '  To undo: main menu > History and undo.')
}

function Show-TweakDetail($t) {
    Write-Host ''
    Write-Host ("  " + (TX $t.title)) -ForegroundColor White
    Write-Host ("  " + (Get-RiskLabel $t.risk)) -ForegroundColor (Get-RiskColor $t.risk) -NoNewline
    $rs = switch ($t.restart) { 'Reboot' { L ' | requiere reiniciar' ' | needs a restart' } 'SignOut' { L ' | requiere cerrar sesión' ' | needs signing out' } 'Explorer' { L ' | reinicia el Explorador' ' | restarts Explorer' } default { '' } }
    $rv = if (Test-Reversible $t) { L ' | se puede deshacer' ' | can be undone' } else { L ' | NO se puede deshacer desde aquí' ' | can NOT be undone from here' }
    Write-Host ($rs + $rv) -ForegroundColor DarkGray
    Write-Line ("  " + (TX $t.summary))
    if (TX $t.why) { Write-Line ("  " + (L 'Por qué: ' 'Why: ') + (TX $t.why)) }
    if (TX $t.downside) { Write-Line ("  " + (L 'Qué pierdes: ' 'Downside: ') + (TX $t.downside)) }
    Write-Dim ("  " + (L 'Fuente: ' 'Source: ') + $t.source)
    foreach ($a in $t.actions) { Write-Dim ("    - " + (TX $a.desc)) }
}
#endregion

#region 1. Niveles / Levels
function Get-LevelTweaks([int]$level) {
    $ids = @{}
    foreach ($l in $script:D.levels) { if ($l.n -le $level) { foreach ($id in $l.adds) { $ids[$id] = $true } } }
    @($script:D.tweaks | Where-Object { $ids.ContainsKey($_.id) })
}

function Show-Levels {
    Invoke-Scan
    while ($true) {
        $items = @()
        foreach ($l in $script:D.levels) {
            $tw = Get-LevelTweaks $l.n
            $rel = @($tw | Where-Object { $script:Scan[$_.id] -ne 'NA' -and $script:Scan[$_.id] -ne 'Unknown' })
            $done = @($rel | Where-Object { $script:Scan[$_.id] -eq 'Applied' })
            $items += @{ Key = [string]$l.n; Text = (TX $l.name); Hint = ("{0}/{1} {2}  |  {3}" -f $done.Count, $rel.Count, (L 'hechos' 'done'), (TX $l.tagline)) }
        }
        $c = Show-Menu (L 'Niveles' 'Levels') $items -intro {
            Write-Line (L '  Paquetes de ajustes ya elegidos. Cada nivel incluye todo lo del anterior:' '  Ready-made sets of tweaks. Each level includes everything in the one before:')
            Write-Line (L '  Rápido < Equilibrado < Juegos < Máximo rendimiento.' '  Quick < Balanced < Gaming < Maximum performance.')
            Write-Host ''
        }
        if ($c -eq '0') { return }
        Show-LevelDetail ($script:D.levels | Where-Object { [string]$_.n -eq $c } | Select-Object -First 1)
    }
}

function Show-LevelDetail($l) {
    $pending = @(Get-LevelTweaks $l.n | Where-Object { ($script:Scan[$_.id] -eq 'NotApplied' -or $script:Scan[$_.id] -eq 'Partial') -and ($_.avoid -eq -1 -or -not (Test-Mask $_.avoid $script:HwIndex)) })
    Show-Header (TX $l.name)
    Write-Line ("  " + (TX $l.what))
    Write-Dim ("  " + (TX $l.example))
    Write-Host ''
    Write-Line ("  " + (L 'Qué ganas: ' 'What you gain: ') + (TX $l.gains))
    Write-Line ("  " + (L 'Cuánto tarda: ' 'How long: ') + (TX $l.duration))
    Write-Host ''
    if ($pending.Count -eq 0) { Write-Ok (L 'Este nivel ya está aplicado en tu equipo.' 'This level is already applied on your PC.'); Wait-Key; return }
    Write-Line ((L '  Cambios que se aplicarán (' '  Changes to apply (') + $pending.Count + '):') 'White'
    $order = @($script:D.categories | ForEach-Object { $_.id })
    foreach ($g in ($pending | Group-Object cat | Sort-Object { $order.IndexOf($_.Name) })) {
        $cn = TX ($script:D.categories | Where-Object { $_.id -eq $g.Name }).name
        Write-Host "  $cn" -ForegroundColor Cyan
        foreach ($t in $g.Group) {
            Write-Host '    - ' -NoNewline; Write-Host (TX $t.title) -NoNewline
            Write-Host ("  " + (Get-RiskLabel $t.risk)) -ForegroundColor (Get-RiskColor $t.risk) -NoNewline
            if (-not (Test-Reversible $t)) { Write-Host (L '  (no se deshace)' '  (not undoable)') -ForegroundColor DarkYellow } else { Write-Host '' }
        }
    }
    if (@($pending | Where-Object { $_.restart -eq 'Reboot' }).Count) { Write-Host ''; Write-Warn (L 'Hará falta reiniciar. Espera a que termine antes de abrir juegos.' 'A restart will be needed. Wait until it finishes before opening games.') }
    Write-Host ''
    if (-not (Confirm-Action ((L 'Se creará un punto de restauración. ¿Aplicar ' 'A restore point will be created. Apply ') + $pending.Count + (L ' cambios?' ' changes?')))) { return }
    if ($l.confirm2 -and -not (Confirm-Action (L 'Máximo quita funciones (búsqueda indexada, hibernación). ¿Seguro?' 'Maximum removes features (indexed search, hibernation). Are you sure?'))) { return }
    Invoke-ApplyList $pending ((L 'Nivel ' 'Level ') + (TX $l.name))
    Wait-Key
}
#endregion

#region 2. Personalizar / Customize
function Show-Customize {
    Invoke-Scan
    $marked = @{}
    while ($true) {
        $items = @(); $i = 0
        $cats = @($script:D.categories | Where-Object { $cid = $_.id; @($script:D.tweaks | Where-Object { $_.cat -eq $cid }).Count -gt 0 })
        foreach ($c in $cats) {
            $i++
            $tw = @($script:D.tweaks | Where-Object { $_.cat -eq $c.id })
            $pend = @($tw | Where-Object { $script:Scan[$_.id] -eq 'NotApplied' -or $script:Scan[$_.id] -eq 'Partial' }).Count
            $m = @($tw | Where-Object { $marked.ContainsKey($_.id) }).Count
            $items += @{ Key = [string]$i; Text = (TX $c.name); Hint = ("{0} {1}{2}" -f $pend, (L 'pendientes' 'pending'), $(if ($m) { ", $m " + (L 'marcados' 'marked') } else { '' })) }
        }
        if ($marked.Count) { $items += @{ Key = 'A'; Text = ((L 'Aplicar los ' 'Apply the ') + $marked.Count + (L ' marcados' ' marked')); Hint = '' } }
        $items += @{ Key = 'R'; Text = (L 'Volver a analizar' 'Scan again'); Hint = '' }
        $c = Show-Menu (L 'Personalizar' 'Customize') $items -intro { Write-Line (L '  Elige una categoría y marca los ajustes que quieras. Luego "A" para aplicarlos.' '  Pick a category and mark the tweaks you want. Then "A" to apply them.'); Write-Host '' }
        if ($c -eq '0') { return }
        if ($c -eq 'R') { Invoke-Scan -Force; continue }
        if ($c -eq 'A') {
            $list = @($script:D.tweaks | Where-Object { $marked.ContainsKey($_.id) })
            Show-Header (L 'Aplicar selección' 'Apply selection')
            foreach ($t in $list) { Write-Line ("  - " + (TX $t.title)) }
            if (Confirm-Action ((L 'Se creará un punto de restauración. ¿Aplicar ' 'A restore point will be created. Apply ') + $list.Count + (L ' cambios?' ' changes?'))) {
                Invoke-ApplyList $list (L 'Personalizado' 'Custom'); $marked = @{}; Wait-Key
            }
            continue
        }
        Show-Category $cats[[int]$c - 1] $marked
    }
}

function Show-Category($cat, $marked) {
    $tw = @($script:D.tweaks | Where-Object { $_.cat -eq $cat.id })
    while ($true) {
        Show-Header (TX $cat.name)
        for ($i = 0; $i -lt $tw.Count; $i++) {
            $t = $tw[$i]; $st = $script:Scan[$t.id]; $mk = Get-StatusMark $st
            Write-Host ('  {0,3} ' -f ($i + 1)) -ForegroundColor Cyan -NoNewline
            Write-Host $(if ($marked.ContainsKey($t.id)) { '[x] ' } else { '[ ] ' }) -NoNewline -ForegroundColor White
            Write-Host $mk.T -ForegroundColor $mk.C -NoNewline
            Write-Host (' ' + (TX $t.title)) -NoNewline
            Write-Host ('  ' + (Get-RiskLabel $t.risk)) -ForegroundColor (Get-RiskColor $t.risk)
        }
        Write-Host ''
        Write-Dim (L '  Escribe números para marcar o desmarcar (1,3,5-8). "v 4" muestra el detalle del 4. "t" marca todos los pendientes seguros. 0 volver.' '  Type numbers to mark or unmark (1,3,5-8). "v 4" shows the details of 4. "t" marks every pending safe one. 0 back.')
        $c = Read-Input '>'
        if ($c -eq '0') { return }
        if ($c -match '^v\s*(\d+)$') { $n = [int]$Matches[1]; if ($n -ge 1 -and $n -le $tw.Count) { Show-Header (TX $cat.name); Show-TweakDetail $tw[$n - 1]; Wait-Key }; continue }
        if ($c -eq 't') { foreach ($t in $tw) { if ($t.risk -eq 'Safe' -and ($script:Scan[$t.id] -eq 'NotApplied' -or $script:Scan[$t.id] -eq 'Partial')) { $marked[$t.id] = $true } }; continue }
        foreach ($n in (Read-Numbers $c $tw.Count)) {
            $t = $tw[$n - 1]
            if ($marked.ContainsKey($t.id)) { $marked.Remove($t.id) }
            elseif ($script:Scan[$t.id] -eq 'NotApplied' -or $script:Scan[$t.id] -eq 'Partial') { $marked[$t.id] = $true }
        }
    }
}
#endregion

#region 3. Mediciones / Measurements
function Show-Measurements {
    while ($true) {
        $all = @(Read-JsonFile 'ps-measurements.json' | ForEach-Object { $_ } | Where-Object { $_ })
        $c = Show-Menu (L 'Mediciones' 'Measurements') @(
            @{ Key = '1'; Text = (L 'Medir 10 segundos' 'Measure 10 seconds'); Hint = '' },
            @{ Key = '2'; Text = (L 'Medir 30 segundos' 'Measure 30 seconds'); Hint = '' },
            @{ Key = '3'; Text = (L 'Medir 60 segundos' 'Measure 60 seconds'); Hint = '' }) -intro {
            Write-Line (L '  Mide el uso real del equipo, con una muestra por segundo. Cierra lo que no uses para comparar mejor.' '  Measures real usage, one sample per second. Close what you are not using for a fairer comparison.')
            Write-Dim ((L '  Guardadas: ' '  Saved: ') + $all.Count + (L ' (se borran solas a los 7 días)' ' (removed automatically after 7 days)'))
            if ($all.Count) { Write-Host ''; Show-MeasureTable $all }
            Write-Host ''
        }
        if ($c -eq '0') { return }
        $secs = @{ '1' = 10; '2' = 30; '3' = 60 }[$c]
        Show-Header (L 'Mediciones' 'Measurements')
        [void](Invoke-Measure $secs)
        Write-Ok (L 'Medición guardada.' 'Measurement saved.')
        Show-MeasureTable @(Read-JsonFile 'ps-measurements.json' | ForEach-Object { $_ } | Where-Object { $_ })
        Wait-Key
    }
}

function Show-MeasureTable($all) {
    $last = $all[-1]; $prev = if ($all.Count -ge 2) { $all[-2] } else { $null }
    Write-Host ('  {0,-28} {1,12} {2,12} {3,12}' -f (L 'Métrica' 'Metric'), (L 'Anterior' 'Previous'), (L 'Última' 'Latest'), (L 'Cambio' 'Change')) -ForegroundColor White
    foreach ($m in $script:Metrics) {
        $now = [double]$last.($m.Id)
        $txt = '-'; $col = 'Gray'
        if ($prev) {
            $d = $now - [double]$prev.($m.Id)
            $txt = ('{0:+0.#;-0.#;0}' -f $d)
            # Lower is better for every metric here.
            $col = if ($d -lt 0) { 'Green' } elseif ($d -gt 0) { 'Yellow' } else { 'Gray' }
            $txt += $(if ($d -lt 0) { L ' (mejor)' ' (better)' } elseif ($d -gt 0) { L ' (peor)' ' (worse)' } else { '' })
        }
        Write-Host ('  {0,-28} {1,12} {2,12} ' -f $(if ($script:Lang -eq 'es') { $m.Es } else { $m.En }), $(if ($prev) { $prev.($m.Id) } else { '-' }), $now) -NoNewline
        Write-Host $txt -ForegroundColor $col
    }
    Write-Dim ('  ' + ([datetime]$last.at).ToLocalTime().ToString('g') + "  |  $($last.seconds) s")
}
#endregion

#region 4. Limpieza / Cleanup
function Show-Cleanup {
    Show-Header (L 'Limpieza' 'Cleanup')
    $targets = @($script:D.cleanup)
    $est = @{}
    $n = 0
    foreach ($t in $targets) {
        $n++
        if ($t.kind -ne 'Folders' -and $t.kind -ne 'WindowsUpdateCache') { continue }
        Write-Step $n $targets.Count ((L 'Midiendo: ' 'Measuring: ') + (TX $t.title))
        $folders = @(Resolve-CleanFolders $t)
        $est[$t.id] = Invoke-Spin (TX $t.title) $script:CleanWork @([string[]]$folders, $t.pattern, $t.recursive, $t.minAgeHours, $false)
    }
    Clear-SpinLine
    $sel = @{}; foreach ($t in $targets) { if ($t.selected) { $sel[$t.id] = $true } }
    while ($true) {
        Show-Header (L 'Limpieza' 'Cleanup')
        for ($i = 0; $i -lt $targets.Count; $i++) {
            $t = $targets[$i]
            $size = if ($est.ContainsKey($t.id)) { Format-Size $est[$t.id].Bytes } else { L 'se calcula al limpiar' 'measured when cleaning' }
            Write-Host ('  {0,3} ' -f ($i + 1)) -ForegroundColor Cyan -NoNewline
            Write-Host $(if ($sel.ContainsKey($t.id)) { '[x] ' } else { '[ ] ' }) -NoNewline
            Write-Host (TX $t.title) -NoNewline
            Write-Host ("  $size") -ForegroundColor DarkGray -NoNewline
            if ($t.risk -ne 'Safe') { Write-Host ('  ' + (Get-RiskLabel $t.risk)) -ForegroundColor (Get-RiskColor $t.risk) } else { Write-Host '' }
            Write-Dim ('        ' + (TX $t.desc))
        }
        Write-Host ''
        Write-Dim (L '  Números para marcar o desmarcar. "v 3" más información. "L" limpiar lo marcado. 0 volver.' '  Numbers to mark or unmark. "v 3" more info. "L" clean what is marked. 0 back.')
        $c = Read-Input '>'
        if ($c -eq '0') { return }
        if ($c -match '^v\s*(\d+)$') { $k = [int]$Matches[1]; if ($k -ge 1 -and $k -le $targets.Count) { Write-Host ''; Write-Line ('  ' + (TX $targets[$k - 1].details)); Wait-Key }; continue }
        if ($c -match '^[lLcC]$') {
            $chosen = @($targets | Where-Object { $sel.ContainsKey($_.id) })
            if (-not $chosen.Count) { continue }
            if (-not (Confirm-Action ((L '¿Limpiar ' 'Clean ') + $chosen.Count + (L ' elementos? Lo borrado no va a la Papelera.' ' items? Deleted files do not go to the Recycle Bin.')))) { continue }
            Invoke-CleanTargets $chosen
            Wait-Key; return
        }
        foreach ($k in (Read-Numbers $c $targets.Count)) { $id = $targets[$k - 1].id; if ($sel.ContainsKey($id)) { $sel.Remove($id) } else { $sel[$id] = $true } }
    }
}

function Invoke-CleanTargets($chosen) {
    $total = 0L
    foreach ($t in $chosen) {
        try {
            switch ($t.kind) {
                'RecycleBin' {
                    Initialize-Native
                    # SHERB_NOCONFIRMATION | SHERB_NOPROGRESSUI | SHERB_NOSOUND
                    $hr = [Optz.Native]::SHEmptyRecycleBin([IntPtr]::Zero, $null, 7)
                    if ($hr -ne 0 -and $hr -ne -2147418113) { throw ('SHEmptyRecycleBin 0x{0:X8}' -f $hr) }
                    Write-Ok (TX $t.title)
                }
                'ComponentStore' {
                    $r = Invoke-Spin (TX $t.title) { param($f) $o = & $f /Online /Cleanup-Image /StartComponentCleanup 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Out = $o } } @("$env:SystemRoot\System32\dism.exe")
                    if ($r.Code -ne 0) { throw ("DISM: " + $r.Out.Trim().Split("`n")[-1]) }
                    Write-Ok (TX $t.title)
                }
                default {
                    $wu = $t.kind -eq 'WindowsUpdateCache'
                    if ($wu) { Stop-Svc 'wuauserv'; Stop-Svc 'bits' }
                    try { $res = Invoke-Spin (TX $t.title) $script:CleanWork @([string[]]@(Resolve-CleanFolders $t), $t.pattern, $t.recursive, $t.minAgeHours, $true) }
                    finally { if ($wu) { Start-Svc 'bits'; Start-Svc 'wuauserv' } }
                    $total += $res.Bytes
                    Write-Ok ((TX $t.title) + ': ' + (Format-Size $res.Bytes) + $(if ($res.Skipped) { (L ' (' ' (') + $res.Skipped + (L ' en uso, se dejaron)' ' in use, kept)') } else { '' }))
                }
            }
        } catch { Write-Fail ((TX $t.title) + ': ' + $_.Exception.Message) }
    }
    Write-Host ''
    Write-Ok ((L 'Listo. Liberado: ' 'Done. Freed: ') + (Format-Size $total))
}
#endregion

#region 5. Programas y apps / Programs and apps
function Show-Programs {
    while ($true) {
        $c = Show-Menu (L 'Programas y apps' 'Programs and apps') @(
            @{ Key = '1'; Text = (L 'Programas' 'Programs'); Hint = '' },
            @{ Key = '2'; Text = (L 'Juegos' 'Games'); Hint = '' },
            @{ Key = '3'; Text = (L 'Apps de la Store' 'Store apps'); Hint = '' })
        if ($c -eq '0') { return }
        if ($c -eq '3') { Show-StoreApps; continue }
        Write-Dim (L '  Leyendo programas instalados...' '  Reading installed programs...')
        $progs = @(Get-InstalledPrograms)
        $list = if ($c -eq '2') { @($progs | Where-Object { $_.IsGame }) } else { @($progs | Where-Object { -not $_.IsGame -and -not $_.IsRuntime }) }
        while ($true) {
            $p = Select-FromList $(if ($c -eq '2') { L 'Juegos' 'Games' } else { L 'Programas' 'Programs' }) $list {
                param($x)
                Write-Host $x.Name -NoNewline
                Write-Host ("  " + $x.Publisher + $(if ($x.SizeKb) { "  " + (Format-Size ($x.SizeKb * 1KB)) } else { '' })) -ForegroundColor DarkGray
            }
            if (-not $p) { break }
            if (Show-ProgramDetail $p) { $list = @($list | Where-Object { $_.Key -ne $p.Key }) }
        }
    }
}

# Returns $true when the program was uninstalled.
function Show-ProgramDetail($p) {
    while ($true) {
        Show-Header $p.Name
        Write-Line ("  " + (L 'Editor: ' 'Publisher: ') + $p.Publisher)
        Write-Line ("  " + (L 'Versión: ' 'Version: ') + $p.Version)
        if ($p.SizeKb) { Write-Line ("  " + (L 'Tamaño: ' 'Size: ') + (Format-Size ($p.SizeKb * 1KB))) }
        if ($p.Folder) { Write-Line ("  " + (L 'Carpeta: ' 'Folder: ') + $p.Folder) }
        Write-Dim ("  " + (L 'Desinstalador: ' 'Uninstaller: ') + $p.Uninstall)
        if ($p.IsGame) { Write-Warn (L 'Si es de un lanzador (Steam, Riot...), mejor desinstálalo desde el lanzador.' 'If it comes from a launcher (Steam, Riot...), better uninstall it from the launcher.') }
        $c = Show-Menu '' @(
            @{ Key = '1'; Text = (L 'Desinstalar' 'Uninstall'); Hint = '' },
            @{ Key = '2'; Text = (L 'Buscar en internet qué es' 'Search the web for what it is'); Hint = '' },
            @{ Key = '3'; Text = (L 'Abrir la carpeta' 'Open the folder'); Hint = '' }) -intro {
            Write-Line ("  " + $p.Name) 'White'
        }
        if ($c -eq '0') { return $false }
        if ($c -eq '2') { Show-SearchLink $p.Name; Wait-Key; continue }
        if ($c -eq '3') { if ($p.Folder -and (Test-Path -LiteralPath $p.Folder)) { Start-Process "$env:SystemRoot\explorer.exe" -ArgumentList "`"$($p.Folder)`"" } else { Write-Warn (L 'No hay carpeta registrada.' 'No folder is registered.'); Wait-Key }; continue }
        if ($c -eq '1') { return (Invoke-Uninstall $p) }
    }
}

function Invoke-Uninstall($p) {
    $cmd = Get-UninstallCommand $p
    if (-not $cmd.Cmd) { Write-Fail (L 'Este programa no tiene desinstalador registrado.' 'This program has no registered uninstaller.'); Wait-Key; return $false }
    Write-Host ''
    Write-Line $(if ($cmd.Silent) { L '  Se quitará sin preguntar.' '  It will be removed without questions.' } else { L '  Se abrirá el desinstalador del programa: sigue sus pasos.' '  The program''s own uninstaller will open: follow its steps.' })
    Write-Dim (L '  Desinstalar no se puede deshacer desde aquí: para volver, reinstala el programa.' '  Uninstalling cannot be undone from here: to go back, reinstall the program.')
    if (-not (Confirm-Action ((L '¿Desinstalar ' 'Uninstall ') + $p.Name + '?'))) { return $false }
    $r = Invoke-Spin (L 'Desinstalando' 'Uninstalling') {
        param($line)
        $file = $line; $arg = ''
        if ($line.StartsWith('"')) { $i = $line.IndexOf('"', 1); $file = $line.Substring(1, $i - 1); $arg = $line.Substring($i + 1).Trim() }
        elseif ($line -match '^(\S+\.exe)\s*(.*)$') { $file = $Matches[1]; $arg = $Matches[2] }
        $pr = Start-Process -FilePath ([Environment]::ExpandEnvironmentVariables($file)) -ArgumentList $arg -Wait -PassThru
        $pr.ExitCode
    } @($cmd.Cmd)
    if ((Test-RegKey $p.Hive $p.Key) -and (Get-RegValue $p.Hive $p.Key 'DisplayName')) {
        Write-Fail ((L 'Sigue instalado (código ' 'Still installed (code ') + $r + (L '). Si cancelaste el desinstalador, es normal.' '). If you cancelled the uninstaller, that is expected.'))
        Wait-Key; return $false
    }
    Write-Ok ((L 'Desinstalado: ' 'Uninstalled: ') + $p.Name)
    $left = @(Find-Leftovers $p)
    if ($left.Count) {
        Write-Host ''
        Write-Line (L '  Restos encontrados (confianza alta):' '  Leftovers found (high confidence):') 'White'
        foreach ($l in $left) { Write-Line ("    - [$($l.Kind)] $($l.Path)  " + $(if ($l.Bytes) { Format-Size $l.Bytes } else { '' })) }
        if (Confirm-Action (L '¿Borrarlos? Archivos a la Papelera; claves con copia .reg.' 'Delete them? Files to the Recycle Bin; keys with a .reg backup.')) {
            foreach ($l in $left) { try { Remove-Leftover $l; Write-Ok $l.Path } catch { Write-Fail ($l.Path + ': ' + $_.Exception.Message) } }
        }
    } else { Write-Ok (L 'No quedaron restos.' 'No leftovers were left behind.') }
    Wait-Key
    $true
}

function Show-StoreApps {
    $r = Invoke-Spin (L 'Leyendo apps de la Store' 'Reading Store apps') {
        param($ps)
        $o = & $ps -NoProfile -NonInteractive -Command "`$ProgressPreference='SilentlyContinue'; Get-AppxPackage | Where-Object { -not `$_.IsFramework -and -not `$_.NonRemovable -and `$_.SignatureKind -eq 'Store' } | ForEach-Object { `$_.Name + '|' + `$_.Version }" 2>$null
        @($o)
    } @("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe")
    $apps = @($r | Where-Object { $_ -and $_.Contains('|') } | ForEach-Object { $a = $_.Split('|'); [pscustomobject]@{ Name = $a[0]; Version = $a[1] } } | Sort-Object Name)
    while ($true) {
        $a = Select-FromList (L 'Apps de la Store' 'Store apps') $apps { param($x) Write-Host $x.Name -NoNewline; Write-Host ("  " + $x.Version) -ForegroundColor DarkGray }
        if (-not $a) { return }
        Show-Header $a.Name
        $c = Show-Menu '' @(@{ Key = '1'; Text = (L 'Desinstalar' 'Uninstall'); Hint = '' }, @{ Key = '2'; Text = (L 'Buscar en internet qué es' 'Search the web for what it is'); Hint = '' }) -intro { Write-Line ("  " + $a.Name) 'White'; Write-Dim (L '  Se puede volver a instalar desde la Microsoft Store.' '  It can be reinstalled from the Microsoft Store.') }
        if ($c -eq '2') { Show-SearchLink $a.Name; Wait-Key }
        if ($c -eq '1' -and (Confirm-Action ((L '¿Desinstalar ' 'Uninstall ') + $a.Name + '?'))) {
            try { Invoke-Spin (L 'Desinstalando' 'Uninstalling') { param($n, $ps) & $ps -NoProfile -NonInteractive -Command "Get-AppxPackage -Name '$n' | Remove-AppxPackage" 2>&1 | Out-String } @($a.Name.Replace("'", "''"), "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe") | Out-Null
                  Write-Ok ((L 'Desinstalada: ' 'Uninstalled: ') + $a.Name); $apps = @($apps | Where-Object { $_.Name -ne $a.Name }) }
            catch { Write-Fail $_.Exception.Message }
            Wait-Key
        }
    }
}
#endregion

#region 6. Reparación / Repair
function Show-Repair {
    while ($true) {
        $items = @(); $i = 0
        foreach ($r in $script:D.repair) { $i++; $items += @{ Key = [string]$i; Text = (TX $r.title); Hint = (TX $r.duration) } }
        $c = Show-Menu (L 'Reparación' 'Repair') $items
        if ($c -eq '0') { return }
        $r = @($script:D.repair)[[int]$c - 1]
        Show-Header (TX $r.title)
        Write-Line ("  " + (TX $r.desc))
        if ($r.when) { Write-Line ("  " + (L 'Cuándo usarlo: ' 'When to use it: ') + (TX $r.when)) }
        if ($r.what) { Write-Dim ("  " + (L 'Qué hace exactamente: ' 'What it does exactly: ') + (TX $r.what)) }
        Write-Line ("  " + (L 'Duración: ' 'Duration: ') + (TX $r.duration))
        foreach ($s in $r.steps) { Write-Dim ("    > $($s.file) $($s.args)") }
        if (-not (Confirm-Action (L '¿Empezar?' 'Start?'))) { continue }
        Invoke-RepairTask $r
        Wait-Key
    }
}

function Invoke-RepairTask($r) {
    $failed = $null; $n = 0; $steps = @($r.steps)
    try {
        foreach ($s in $steps) {
            $n++
            $res = Invoke-Spin ((L 'Paso ' 'Step ') + "$n/$($steps.Count): $($s.file) $($s.args)") {
                param($f, $a)
                $psi = New-Object Diagnostics.ProcessStartInfo
                $psi.FileName = [Environment]::ExpandEnvironmentVariables($f); $psi.Arguments = [Environment]::ExpandEnvironmentVariables($a)
                $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
                $p = [Diagnostics.Process]::Start($psi); $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync(); $p.WaitForExit()
                @{ Code = $p.ExitCode; Out = ($o.Result + $e.Result) }
            } @($s.file, $s.args)
            if ($res.Code -ne 0 -and -not $s.tolerate) {
                $failed = "$($s.file) $($s.args) (" + (L 'código ' 'code ') + $res.Code + '): ' + (($res.Out -replace "`0", '').Trim() -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 2) -join ' '
                break
            }
        }
    } finally {
        foreach ($s in @($r.cleanup)) { $x = Invoke-Exe $s.file $s.args 120; if (-not $x.Ok -and -not $s.tolerate -and -not $failed) { $failed = "$($s.file) $($s.args): $($x.Out)$($x.Err)".Trim() } }
    }
    if ($failed) { Write-Fail $failed; return }
    Write-Ok ((L 'Terminado: ' 'Finished: ') + (TX $r.title))
    if ($r.explorer) { Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 800; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process "$env:SystemRoot\explorer.exe" }; Write-Ok (L 'Explorador reiniciado.' 'Explorer restarted.') }
    if ($r.reboot) { Write-Warn (L 'Reinicia el equipo para terminar.' 'Restart the PC to finish.') }
}
#endregion

#region 7. Programas de inicio / Startup programs
function Show-Startup {
    while ($true) {
        $items = @(Get-StartupItems)
        $sel = Select-FromList (L 'Programas de inicio' 'Startup programs') $items {
            param($x)
            Write-Host $(if ($x.Enabled) { L '[activo]   ' '[on]       ' } else { L '[apagado]  ' '[off]      ' }) -ForegroundColor $(if ($x.Enabled) { 'Green' } else { 'DarkGray' }) -NoNewline
            Write-Host $x.Name -NoNewline; Write-Host ("  " + $x.Where) -ForegroundColor DarkGray
        } -intro {
            Write-Line (L '  Lo que arranca con Windows. Apagarlo no lo desinstala; se vuelve a encender aquí o en el Administrador de tareas.' '  What starts with Windows. Turning it off does not uninstall it; turn it back on here or in Task Manager.')
            Write-Host ''
        }
        if (-not $sel) { return }
        Show-Header $sel.Name
        Write-Dim ("  " + $sel.Command)
        $c = Show-Menu '' @(@{ Key = '1'; Text = $(if ($sel.Enabled) { L 'Desactivar al inicio' 'Turn off at startup' } else { L 'Activar al inicio' 'Turn on at startup' }); Hint = '' },
            @{ Key = '2'; Text = (L 'Buscar en internet qué es' 'Search the web for what it is'); Hint = '' }) -intro { Write-Line ("  " + $sel.Name) 'White' }
        if ($c -eq '1') { try { Set-StartupEnabled $sel (-not $sel.Enabled); Write-Ok $(if ($sel.Enabled) { L 'Activado.' 'Turned on.' } else { L 'Desactivado. Hará efecto en el próximo inicio.' 'Turned off. Takes effect at the next sign-in.' }) } catch { Write-Fail $_.Exception.Message }; Wait-Key }
        if ($c -eq '2') { Show-SearchLink $sel.Name; Wait-Key }
    }
}
#endregion

#region 8. Servicios / Services
function Get-ServiceOwners {
    $map = @{}
    foreach ($l in $script:D.levels) { foreach ($id in $l.adds) { $t = $script:TweakById[$id]; if (-not $t) { continue }; foreach ($a in $t.actions) { if ($a.k -eq 'svc' -and -not $map.ContainsKey($a.name)) { $map[$a.name] = TX $l.name } } } }
    $map
}

# Manual changes go to the journal like any tweak, so History can undo them.
function Invoke-ManualChange([string]$id, [string]$title, $action) {
    $t = Get-TweakForUndo $id
    $session = New-Session $title
    $e = New-Entry $id
    $rec = [pscustomobject]@{ index = 0; desc = 'manual'; snap = (Get-ActionSnapshot $t $t.actions[0]) }
    try { & $action; $e.result = 'Applied'; $e.actions = @($rec) } catch { $e.result = 'Failed'; $e.error = $_.Exception.Message }
    $session.entries = @($e)
    Save-Session $session
    $e
}

function Show-Services {
    $owners = Get-ServiceOwners
    $guide = @{}; foreach ($g in $script:D.serviceGuide) { $guide[$g.name] = $g }
    $filter = 'all'
    while ($true) {
        $svcs = @(Get-CimInstance Win32_Service -Property Name, DisplayName, StartMode, State, PathName | Sort-Object DisplayName)
        if ($filter -eq 'third') { $svcs = @($svcs | Where-Object { $_.PathName -and $_.PathName -notmatch [regex]::Escape($env:SystemRoot) }) }
        $sel = Select-FromList (L 'Servicios' 'Services') $svcs {
            param($x)
            $mode = Get-ModeName $(switch ($x.StartMode) { 'Auto' { 'Automatic' } 'Manual' { 'Manual' } 'Disabled' { 'Disabled' } default { $x.StartMode } })
            Write-Host ("{0,-46}" -f $(if ($x.DisplayName.Length -gt 45) { $x.DisplayName.Substring(0, 44) + '.' } else { $x.DisplayName })) -NoNewline
            Write-Host ("{0,-24}" -f $mode) -ForegroundColor DarkGray -NoNewline
            Write-Host $(if ($x.State -eq 'Running') { L 'en marcha' 'running' } else { '' }) -ForegroundColor DarkGray -NoNewline
            if ($owners.ContainsKey($x.Name)) { Write-Host ((L '  nivel ' '  level ') + $owners[$x.Name]) -ForegroundColor Cyan } else { Write-Host '' }
        } -intro {
            Write-Line $(if ($filter -eq 'third') { L '  Mostrando solo servicios de terceros. "f" para ver todos.' '  Showing third-party services only. "f" to show all.' } else { L '  "f" para ver solo los de terceros.' '  "f" to show third-party ones only.' })
            Write-Host ''
        } -extraHelp (L ', f filtro' ', f filter')
        if (-not $sel) { return }
        if ($sel -is [string]) { if ($sel -eq 'f') { $filter = if ($filter -eq 'all') { 'third' } else { 'all' } }; continue }
        Show-ServiceDetail $sel $guide $owners
    }
}

function Show-ServiceDetail($s, $guide, $owners) {
    $mode = Get-SvcMode $s.Name
    Show-Header $s.DisplayName
    Write-Dim ("  " + $s.Name + "  |  " + (Get-ModeName $mode) + "  |  " + $(if ($s.State -eq 'Running') { L 'en marcha' 'running' } else { L 'detenido' 'stopped' }))
    $g = $guide[$s.Name]
    if ($g) {
        Write-Line ("  " + (TX $g.what))
        $adv = switch ($g.advice) { 'Keep' { L 'Recomendación: déjalo como está.' 'Advice: leave it as it is.' } 'ManualIsFine' { L 'Recomendación: en Manual está bien; arranca solo cuando hace falta.' 'Advice: Manual is fine; it starts only when needed.' } default { (L 'Recomendación: puedes deshabilitarlo ' 'Advice: you can disable it ') + (TX $g.when) + '.' } }
        Write-Line ("  " + $adv) $(if ($g.advice -eq 'Keep') { 'Yellow' } else { 'Green' })
    } else { Write-Warn (L 'Sin datos: búscalo antes de tocarlo.' 'No data: look it up before changing it.') }
    if ($owners.ContainsKey($s.Name)) { Write-Line ((L '  Lo cambia el nivel ' '  Changed by the level ') + $owners[$s.Name] + '.') 'Cyan' }
    $c = Show-Menu '' @(
        @{ Key = '1'; Text = (Get-ModeName 'Automatic'); Hint = '' }, @{ Key = '2'; Text = (Get-ModeName 'AutomaticDelayed'); Hint = '' },
        @{ Key = '3'; Text = 'Manual'; Hint = '' }, @{ Key = '4'; Text = (Get-ModeName 'Disabled'); Hint = '' },
        @{ Key = '5'; Text = (L 'Buscar en internet qué es' 'Search the web for what it is'); Hint = '' }) -intro { Write-Line ("  " + $s.DisplayName + ': ' + (L 'elegir el tipo de inicio' 'choose the startup type')) 'White' }
    if ($c -eq '0') { return }
    if ($c -eq '5') { Show-SearchLink $s.DisplayName; Wait-Key; return }
    $new = @{ '1' = 'Automatic'; '2' = 'AutomaticDelayed'; '3' = 'Manual'; '4' = 'Disabled' }[$c]
    if ($new -eq $mode) { return }
    if (-not (Confirm-Action ((L 'Cambiar a ' 'Change to ') + (Get-ModeName $new) + '?'))) { return }
    $e = Invoke-ManualChange ('svc:' + $s.Name) ((L 'Servicio ' 'Service ') + $s.Name) { Set-SvcMode $s.Name $new; if ($new -eq 'Disabled') { Stop-Svc $s.Name } }
    if ($e.result -eq 'Applied') { Write-Ok ((L 'Hecho. Se deshace desde Historial.' 'Done. Undo it from History.')) } else { Write-Fail $e.error }
    Wait-Key
}
#endregion

#region 9. Tareas / Scheduled tasks
function Get-TaskNote([string]$path) {
    $name = $path.Split('\')[-1]
    foreach ($r in $script:D.taskGuide) { if ((-not $r.nameOnly -and $path -match $r.pattern) -or ($r.nameOnly -and $name -match $r.pattern)) { return $r } }
    $null
}

function Show-Tasks {
    $filter = 'third'
    while ($true) {
        $script:TaskCache = $null
        $tasks = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Sort-Object TaskPath, TaskName)
        if ($filter -eq 'third') { $tasks = @($tasks | Where-Object { $_.TaskPath -notlike '\Microsoft\*' }) }
        $sel = Select-FromList (L 'Tareas programadas' 'Scheduled tasks') $tasks {
            param($x)
            Write-Host $(if ([string]$x.State -eq 'Disabled') { L '[apagada] ' '[off]     ' } else { L '[activa]  ' '[on]      ' }) -NoNewline -ForegroundColor $(if ([string]$x.State -eq 'Disabled') { 'DarkGray' } else { 'Green' })
            Write-Host ($x.TaskPath + $x.TaskName)
        } -intro {
            Write-Line $(if ($filter -eq 'third') { L '  Mostrando las de terceros (actualizadores, fabricantes). "f" para ver también las de Windows.' '  Showing third-party ones (updaters, vendors). "f" to include Windows ones.' } else { L '  Mostrando todas. "f" para ver solo las de terceros.' '  Showing all. "f" for third-party only.' })
            Write-Host ''
        } -extraHelp (L ', f filtro' ', f filter')
        if (-not $sel) { return }
        if ($sel -is [string]) { if ($sel -eq 'f') { $filter = if ($filter -eq 'all') { 'third' } else { 'all' } }; continue }
        $path = $sel.TaskPath + $sel.TaskName
        $enabled = [string]$sel.State -ne 'Disabled'
        Show-Header $sel.TaskName
        Write-Dim ("  " + $path)
        $note = Get-TaskNote $path
        if ($note) {
            Write-Line ("  " + (TX $note.what) + $(if ($note.estimated) { L ' (estimado por el nombre)' ' (estimated from the name)' } else { '' }))
            Write-Line ("  " + (L 'Si la desactivas: ' 'If you turn it off: ') + (TX $note.ifOff))
        } else { Write-Warn (L 'Sin datos: búscala antes de tocarla.' 'No data: look it up before changing it.') }
        $c = Show-Menu '' @(@{ Key = '1'; Text = $(if ($enabled) { L 'Desactivar' 'Turn off' } else { L 'Activar' 'Turn on' }); Hint = '' },
            @{ Key = '2'; Text = (L 'Buscar en internet qué es' 'Search the web for what it is'); Hint = '' }) -intro { Write-Line ("  " + $sel.TaskName) 'White' }
        if ($c -eq '2') { Show-SearchLink $sel.TaskName; Wait-Key }
        if ($c -eq '1') {
            $e = Invoke-ManualChange ('task:' + $path) ((L 'Tarea ' 'Task ') + $sel.TaskName) { Set-TaskEnabled $path (-not $enabled) }
            if ($e.result -eq 'Applied') { Write-Ok (L 'Hecho. Se deshace desde Historial.' 'Done. Undo it from History.') } else { Write-Fail $e.error }
            Wait-Key
        }
    }
}
#endregion

#region 10. Red y DNS / Network and DNS
function Show-Dns {
    while ($true) {
        $ads = @(Get-ActiveAdapters)
        $hasBackup = Test-Path -LiteralPath (Get-DataPath 'ps-dns-backup.json')
        $items = @(); $i = 0
        foreach ($p in $script:D.dns) { $i++; $items += @{ Key = [string]$i; Text = $p.name; Hint = ((($p.v4) -join ', ') + '  ' + (TX $p.desc)) } }
        $items += @{ Key = 'M'; Text = (L 'Medir la velocidad de cada DNS' 'Measure each DNS speed'); Hint = '' }
        if ($hasBackup) { $items += @{ Key = 'V'; Text = (L 'Volver al DNS anterior' 'Go back to the previous DNS'); Hint = '' } }
        $c = Show-Menu (L 'Red y DNS' 'Network and DNS') $items -intro {
            Write-Line (L '  Ahora mismo:' '  Right now:') 'White'
            if (-not $ads.Count) { Write-Warn (L 'No hay ningún adaptador de red conectado.' 'No network adapter is connected.') }
            foreach ($a in $ads) {
                $m = Get-DnsMatch $a.V4
                $what = if ($m) { $m.name } elseif ($a.Automatic) { L 'Automático, de tu router' 'Automatic, from your router' } else { L 'Personalizado' 'Custom' }
                Write-Host '  [en uso] ' -ForegroundColor Green -NoNewline; Write-Host "$what  " -NoNewline; Write-Host ((L 'en ' 'on ') + $a.Name + '  ' + ($a.V4 -join ', ')) -ForegroundColor DarkGray
            }
            Write-Host ''
        }
        if ($c -eq '0') { return }
        if ($c -eq 'V') { if (Restore-Dns) { Write-Ok (L 'Volviste a tu DNS anterior.' 'You are back on your previous DNS.') } else { Write-Fail (L 'No se pudo restaurar en todos los adaptadores; la copia se conserva.' 'Could not restore every adapter; the backup is kept.') }; Wait-Key; continue }
        if ($c -eq 'M') {
            Show-Header (L 'Velocidad de DNS' 'DNS speed')
            foreach ($p in $script:D.dns) {
                $ms = Invoke-Spin $p.name { param($srv) $t = @(); foreach ($d in 'www.microsoft.com', 'www.wikipedia.org', 'www.bing.com') { $sw = [Diagnostics.Stopwatch]::StartNew(); try { Resolve-DnsName -Name $d -Server $srv -DnsOnly -NoHostsFile -QuickTimeout -ErrorAction Stop | Out-Null; $t += $sw.Elapsed.TotalMilliseconds } catch { } }; if ($t.Count) { [math]::Round((@($t | Sort-Object))[[int][math]::Floor($t.Count / 2)]) } } @($p.v4[0])
                if ($null -ne $ms) { Write-Line ("  {0,-26} {1,5} ms" -f $p.name, $ms) } else { Write-Fail ("{0}: " -f $p.name + (L 'sin respuesta' 'no answer')) }
            }
            Wait-Key; continue
        }
        $p = @($script:D.dns)[[int]$c - 1]
        if (-not $ads.Count) { continue }
        if (-not (Confirm-Action ((L 'Usar ' 'Use ') + $p.name + (L ' en ' ' on ') + (($ads | ForEach-Object { $_.Name }) -join ', ') + '?'))) { continue }
        foreach ($a in $ads) { try { Set-AdapterDns $a $p; Write-Ok ($p.name + (L ' activo en ' ' active on ') + $a.Name) } catch { Write-Fail ($a.Name + ': ' + $_.Exception.Message) } }
        Wait-Key
    }
}
#endregion

#region 11. Modo juego / Game mode
function Show-GameMode {
    $on = Test-Path -LiteralPath (Get-DataPath 'ps-gamemode.json')
    Show-Header (L 'Modo juego' 'Game mode')
    if ($on) {
        Write-Ok (L 'El modo juego está activo.' 'Game mode is on.')
        if (Confirm-Action (L '¿Desactivarlo y devolver todo como estaba?' 'Turn it off and put everything back?')) {
            if (Stop-GameMode) { Write-Ok (L 'Modo juego desactivado: plan de energía y actualizaciones como antes.' 'Game mode off: power plan and updates as before.') }
            Write-Dim (L '  Los programas cerrados no se vuelven a abrir solos.' '  Closed programs do not reopen by themselves.')
        }
        Wait-Key; return
    }
    Write-Line (L '  Mientras está activo: plan de energía Alto rendimiento, actualizaciones en pausa 1 día y, si quieres, se cierran apps en segundo plano. Al desactivarlo, todo vuelve a como estaba.' '  While on: High performance power plan, updates paused for 1 day and, if you want, background apps are closed. Turning it off puts everything back.')
    $running = @(Get-RunningBackgroundApps)
    $close = @()
    if ($running.Count) {
        Write-Host ''
        Write-Line (L '  Apps en segundo plano abiertas ahora:' '  Background apps running now:') 'White'
        for ($i = 0; $i -lt $running.Count; $i++) { Write-Line ("  {0,3}  {1}" -f ($i + 1), $running[$i].name) }
        $c = Read-Input (L 'Números de las que cerrar (Enter = ninguna):' 'Numbers of the ones to close (Enter = none):')
        $close = @(Read-Numbers $c $running.Count | ForEach-Object { $running[$_ - 1].exe })
    }
    if (-not (Confirm-Action (L '¿Activar el modo juego?' 'Turn game mode on?'))) { return }
    $s = Start-GameMode $close
    Write-Ok (L 'Modo juego activo.' 'Game mode on.')
    if ($s.closed.Count) { Write-Ok ((L 'Cerradas: ' 'Closed: ') + ($s.closed -join ', ')) }
    Write-Dim (L '  Vuelve aquí para desactivarlo cuando termines de jugar.' '  Come back here to turn it off when you finish playing.')
    Wait-Key
}
#endregion

#region 12. Historial y deshacer / History and undo
function Get-EntryTitle([string]$id) {
    if ($script:TweakById.ContainsKey($id)) { return TX $script:TweakById[$id].title }
    if ($id -like 'svc:*') { return (L 'Servicio ' 'Service ') + $id.Substring(4) }
    if ($id -like 'task:*') { return (L 'Tarea ' 'Task ') + $id.Substring(5) }
    $id
}

function Show-History {
    while ($true) {
        $sessions = @(Get-Journal | Sort-Object id -Descending)
        $drift = @()
        if ($script:Scan) { $drift = @(Get-Drift) }
        $items = @(); $i = 0
        foreach ($s in $sessions) {
            $i++
            $ap = @($s.entries | Where-Object { $_.result -eq 'Applied' }).Count
            $open = @($s.entries | Where-Object { $_.result -eq 'Applied' -and -not $_.reverted }).Count
            $items += @{ Key = [string]$i; Text = (([datetime]$s.started).ToLocalTime().ToString('g') + '  ' + $s.title); Hint = ("$ap " + (L 'aplicados' 'applied') + ", $open " + (L 'sin deshacer' 'not undone')) }
        }
        if ($drift.Count) { $items += @{ Key = 'R'; Text = ((L 'Cambios revertidos por Windows: ' 'Changes reverted by Windows: ') + $drift.Count); Hint = (L 'volver a aplicarlos' 'apply them again') } }
        $c = Show-Menu (L 'Historial y deshacer' 'History and undo') $items -intro {
            Write-Dim (L '  Solo lo hecho desde PowerShell. Lo hecho con Optimizzzer.exe se deshace desde el .exe.' '  Only what was done from PowerShell. Changes made with Optimizzzer.exe are undone from the .exe.')
            if (-not $sessions.Count) { Write-Host ''; Write-Line (L '  Todavía no hiciste ningún cambio.' '  You have not changed anything yet.') }
            Write-Host ''
        }
        if ($c -eq '0') { return }
        if ($c -eq 'R') {
            Show-Header (L 'Cambios revertidos por Windows' 'Changes reverted by Windows')
            foreach ($t in $drift) { Write-Line ("  - " + (TX $t.title)) }
            if (Confirm-Action (L '¿Volver a aplicarlos?' 'Apply them again?')) { Invoke-ApplyList $drift (L 'Volver a aplicar' 'Apply again') }
            Wait-Key; continue
        }
        Show-SessionDetail $sessions[[int]$c - 1].id
    }
}

function Show-SessionDetail([string]$sid) {
    while ($true) {
        $s = Get-Journal | Where-Object { $_.id -eq $sid } | Select-Object -First 1
        $entries = @($s.entries)
        Show-Header $s.title
        Write-Dim ("  " + ([datetime]$s.started).ToLocalTime().ToString('g') + '  |  ' + $(if ($s.restorePoint) { L 'con punto de restauración' 'with a restore point' } else { L 'sin punto de restauración' 'without a restore point' }))
        Write-Host ''
        for ($i = 0; $i -lt $entries.Count; $i++) {
            $e = $entries[$i]
            $st = if ($e.result -eq 'Applied' -and $e.reverted) { @((L '[deshecho]  ' '[undone]    '), 'DarkGray') } elseif ($e.result -eq 'Applied') { @((L '[aplicado]  ' '[applied]   '), 'Green') } elseif ($e.result -eq 'Failed') { @((L '[falló]     ' '[failed]    '), 'Red') } elseif ($e.result -eq 'Blocked') { @((L '[protegido] ' '[protected] '), 'Yellow') } else { @((L '[ya estaba] ' '[skipped]   '), 'DarkGray') }
            Write-Host ('  {0,3}  ' -f ($i + 1)) -ForegroundColor Cyan -NoNewline
            Write-Host $st[0] -ForegroundColor $st[1] -NoNewline
            Write-Host (Get-EntryTitle $e.tweak)
        }
        Write-Host ''
        Write-Dim (L '  "D" deshace toda la sesión. Un número deshace ese cambio. 0 volver.' '  "D" undoes the whole session. A number undoes that change. 0 back.')
        $c = Read-Input '>'
        if ($c -eq '0') { return }
        if ($c -match '^[dD]$') {
            if (-not (Confirm-Action (L '¿Deshacer toda esta sesión?' 'Undo this whole session?'))) { continue }
            $r = Undo-Session $sid
            if ($r.Reverted.Count) { Write-Ok ((L 'Deshechos: ' 'Undone: ') + $r.Reverted.Count) }
            foreach ($x in $r.NotReversible) { Write-Warn ((Get-EntryTitle $x) + (L ': no se puede deshacer (reinstálalo desde la Store o su web).' ': cannot be undone (reinstall it from the Store or its website).')) }
            foreach ($x in $r.Failed) { Write-Fail ((Get-EntryTitle $x) + (L ': no se pudo deshacer; puedes reintentarlo.' ': could not be undone; you can retry.')) }
            if ($script:Scan) { foreach ($x in $r.Reverted) { if ($script:TweakById[$x]) { $script:Scan[$x] = Get-StatusSafe $script:TweakById[$x] } } }
            Wait-Key; continue
        }
        if ($c -match '^\d+$' -and [int]$c -ge 1 -and [int]$c -le $entries.Count) {
            $e = $entries[[int]$c - 1]
            if ($e.result -ne 'Applied' -or $e.reverted) { continue }
            if (-not (Confirm-Action ((L '¿Deshacer "' 'Undo "') + (Get-EntryTitle $e.tweak) + '"?'))) { continue }
            $r = Undo-Tweak $e.tweak
            switch ($r) {
                'Reverted' { Write-Ok (L 'Deshecho.' 'Undone.') }
                'NotReversible' { Write-Warn (L 'No se puede deshacer desde aquí.' 'Cannot be undone from here.') }
                default { Write-Fail (L 'No se pudo deshacer; puedes reintentarlo.' 'Could not be undone; you can retry.') }
            }
            if ($script:Scan -and $script:TweakById[$e.tweak]) { $script:Scan[$e.tweak] = Get-StatusSafe $script:TweakById[$e.tweak] }
            Wait-Key
        }
    }
}
#endregion

#region 13. Bajo tu responsabilidad / At your own risk
function Show-RiskZone {
    $set = Get-Settings
    if (-not $set.riskAccepted) {
        Show-Header (L 'Bajo tu responsabilidad' 'At your own risk')
        Write-Line (L '  Estas opciones quitan partes de Windows o desactivan protecciones. Microsoft no las admite y una actualización puede devolverlas o fallar. Cada una dice qué pierdes y cómo volver atrás. Úsalas solo si sabes lo que haces.' '  These options remove parts of Windows or turn protections off. Microsoft does not support them and an update may bring them back or fail. Each one says what you lose and how to go back. Use them only if you know what you are doing.') 'Yellow'
        Write-Dim (L '  Texto completo: docs/RESPONSABILIDAD.md en el repositorio.' '  Full text: docs/RESPONSABILIDAD.md in the repository.')
        if (-not (Confirm-Action (L '¿Lo entiendes y aceptas?' 'Do you understand and accept?'))) { return }
        $set.riskAccepted = $true; Save-Settings $set
    }
    while ($true) {
        $items = @(); $i = 0
        foreach ($r in $script:D.risk) { $i++; $items += @{ Key = [string]$i; Text = (TX $r.title); Hint = '' } }
        $until = Get-PausedUntil
        $items += @{ Key = 'W'; Text = (L 'Pausar Windows Update hasta una fecha' 'Pause Windows Update until a date'); Hint = $(if ($until) { (L 'en pausa hasta ' 'paused until ') + $until.ToLocalTime().ToString('d') } else { '' }) }
        $items += @{ Key = 'B'; Text = (L 'Copia de seguridad del registro (.reg)' 'Registry backup (.reg)'); Hint = '' }
        $c = Show-Menu (L 'Bajo tu responsabilidad' 'At your own risk') $items
        if ($c -eq '0') { return }
        if ($c -eq 'W') { Show-UpdatePause; continue }
        if ($c -eq 'B') { Invoke-RegistryBackup; Wait-Key; continue }
        Show-RiskItem @($script:D.risk)[[int]$c - 1]
    }
}

function Show-RiskItem($r) {
    Show-Header (TX $r.title)
    $state = $null
    if ($r.detect) { try { $state = ((Invoke-Spin (L 'Comprobando el estado' 'Checking the state') { param($ps, $sc) $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($sc)); & $ps -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $enc 2>$null } @("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe", $r.detect)) | Out-String).Trim() } catch { } }
    Write-Line ("  " + (TX $r.what))
    Write-Line ("  " + (L 'Qué pierdes: ' 'What you lose: ') + (TX $r.lose)) 'Yellow'
    Write-Line ("  " + (L 'Cómo volver: ' 'How to go back: ') + (TX $r.back))
    if ($r.id -eq 'defender') {
        try { $ds = (Invoke-WinPS $script:D.defenderStatus 60).Out.Trim() } catch { $ds = 'none' }
        if ($ds -match '^(True|False)\|(True|False)') {
            Write-Dim ((L '  Protección en tiempo real: ' '  Real-time protection: ') + $Matches[1] + (L '  |  Protección contra alteraciones: ' '  |  Tamper protection: ') + $Matches[2])
            if ($Matches[2] -eq 'True') { Write-Warn (L 'Primero apaga la Protección contra alteraciones en Seguridad de Windows, o Windows ignorará el cambio.' 'First turn off Tamper Protection in Windows Security, or Windows will ignore the change.') }
        }
    }
    if ($state) { Write-Dim ((L '  Estado actual: ' '  Current state: ') + $(if ($state -match 'on') { L 'presente / activo' 'present / on' } else { L 'quitado / apagado' 'removed / off' })) }
    $items = @(@{ Key = '1'; Text = (L 'Aplicar' 'Apply'); Hint = '' })
    if ($r.revert) { $items += @{ Key = '2'; Text = (L 'Volver atrás' 'Go back'); Hint = '' } }
    $items += @{ Key = '3'; Text = (L 'Guardar como script .ps1 para revisarlo' 'Save as a .ps1 script to review it'); Hint = '' }
    if ($r.id -eq 'defender') { $items += @{ Key = '4'; Text = (L 'Abrir Seguridad de Windows' 'Open Windows Security'); Hint = '' } }
    $c = Show-Menu '' $items -intro { Write-Line ("  " + (TX $r.title)) 'White' }
    switch ($c) {
        '1' { if (Confirm-Action (L '¿Aplicar? Revisa antes qué pierdes.' 'Apply? Check what you lose first.')) { $x = Invoke-Spin (L 'Aplicando' 'Applying') { param($ps, $sc) $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($sc)); $o = & $ps -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $enc 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Out = $o } } @("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe", $r.apply); if ($x.Code -eq 0) { Write-Ok (L 'Hecho.' 'Done.') } else { Write-Fail $x.Out.Trim() } }; Wait-Key }
        '2' { if (Confirm-Action (L '¿Volver atrás?' 'Go back?')) { $x = Invoke-Spin (L 'Volviendo atrás' 'Going back') { param($ps, $sc) $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($sc)); $o = & $ps -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $enc 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Out = $o } } @("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe", $r.revert); if ($x.Code -eq 0) { Write-Ok (L 'Hecho.' 'Done.') } else { Write-Fail $x.Out.Trim() } }; Wait-Key }
        '3' {
            $file = Join-Path ([Environment]::GetFolderPath('MyDocuments')) ("optimizzzer-$($r.id).ps1")
            $text = "# Optimizzzer: $(TX $r.title)`r`n# $(TX $r.lose)`r`n`r`n$($r.apply)`r`n`r`n# $(TX $r.back)`r`n" + $(if ($r.revert) { ($r.revert -split "`r?`n" | ForEach-Object { "# $_" }) -join "`r`n" } else { '' })
            [IO.File]::WriteAllText($file, $text, (New-Object Text.UTF8Encoding($true)))
            Write-Ok ((L 'Guardado en ' 'Saved to ') + $file); Wait-Key
        }
        '4' { Start-Process "$env:SystemRoot\explorer.exe" -ArgumentList 'windowsdefender://threatsettings' }
    }
}

function Show-UpdatePause {
    $until = Get-PausedUntil
    $items = @(@{ Key = '1'; Text = (L '1 año' '1 year'); Hint = '' }, @{ Key = '2'; Text = (L '5 años' '5 years'); Hint = '' }, @{ Key = '3'; Text = (L 'Lo máximo que acepte Windows' 'As long as Windows accepts'); Hint = '' })
    if ($until) { $items += @{ Key = 'R'; Text = (L 'Reanudar actualizaciones' 'Resume updates'); Hint = '' } }
    $c = Show-Menu (L 'Pausar Windows Update' 'Pause Windows Update') $items -intro {
        Write-Line (L '  Sin actualizaciones tampoco llegan los parches de seguridad. Windows puede acortar la pausa: se muestra la fecha que de verdad quedó.' '  Without updates, security fixes do not arrive either. Windows may shorten the pause: the date that really stuck is shown.') 'Yellow'
        if ($until) { Write-Ok ((L 'En pausa hasta ' 'Paused until ') + $until.ToLocalTime().ToString('D')) }
        Write-Host ''
    }
    if ($c -eq '0') { return }
    if ($c -eq 'R') { Resume-Updates; Write-Ok (L 'Actualizaciones reanudadas.' 'Updates resumed.'); Wait-Key; return }
    $now = (Get-Date).ToUniversalTime()
    $target = switch ($c) { '1' { $now.AddYears(1) } '2' { $now.AddYears(5) } default { $now.AddDays($script:D.maxPauseDays) } }
    if (-not (Confirm-Action (L '¿Pausar las actualizaciones?' 'Pause updates?'))) { return }
    Set-UpdatePause $target
    $real = Get-PausedUntil
    if ($real) { Write-Ok ((L 'En pausa hasta ' 'Paused until ') + $real.ToLocalTime().ToString('D')) } else { Write-Warn (L 'Windows no aceptó la pausa.' 'Windows did not accept the pause.') }
    Wait-Key
}

function Invoke-RegistryBackup {
    $dir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) ('Optimizzzer-registro-' + (Get-Date -Format 'yyyyMMdd-HHmm'))
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    foreach ($k in @(@('HKCU', 'HKCU.reg'), @('HKLM\SOFTWARE', 'HKLM-SOFTWARE.reg'))) {
        $r = Invoke-Spin ((L 'Exportando ' 'Exporting ') + $k[0]) { param($key, $file) $o = & reg.exe export $key $file /y 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Out = $o } } @($k[0], (Join-Path $dir $k[1]))
        if ($r.Code -eq 0) { Write-Ok ($k[0] + ' -> ' + (Join-Path $dir $k[1])) } else { Write-Fail ($k[0] + ': ' + $r.Out.Trim()) }
    }
}
#endregion

#region 14. Datos y rastros / Data and traces
function Show-Data {
    while ($true) {
        $files = @(Get-ChildItem -LiteralPath $script:DataDir -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'ps-*' })
        $c = Show-Menu (L 'Datos y rastros' 'Data and traces') @(@{ Key = '1'; Text = (L 'Borrar los datos de la versión PowerShell' 'Delete the PowerShell edition data'); Hint = '' }) -intro {
            Write-Line (L '  El script corre en memoria. Solo guarda estos archivos, en:' '  The script runs in memory. It only keeps these files, in:')
            Write-Dim ("  " + $script:DataDir)
            if (-not $files.Count) { Write-Ok (L 'No hay nada guardado.' 'Nothing is saved.') }
            foreach ($f in $files) {
                $why = switch -Wildcard ($f.Name) {
                    'ps-journal*' { L 'historial para deshacer (necesario para deshacer)' 'undo history (needed to undo)' }
                    'ps-dns-backup*' { L 'tu DNS anterior (necesario para volver)' 'your previous DNS (needed to go back)' }
                    'ps-gamemode*' { L 'modo juego activo (necesario para desactivarlo)' 'active game mode (needed to turn it off)' }
                    'ps-measurements*' { L 'mediciones (se borran a los 7 días)' 'measurements (removed after 7 days)' }
                    default { L 'ajustes del script' 'script settings' }
                }
                Write-Line ("  - {0,-26} {1,8}  {2}" -f $f.Name, (Format-Size $f.Length), $why)
            }
            Write-Dim (L '  Los datos de Optimizzzer.exe en la misma carpeta se borran desde el .exe (Ajustes > Datos y rastros).' '  Optimizzzer.exe data in the same folder is deleted from the .exe (Settings > Data and traces).')
            Write-Host ''
        }
        if ($c -eq '0') { return }
        if (Test-HasUndo) { Write-Warn (L 'Todavía hay cambios sin deshacer: sin el historial no podrás deshacerlos.' 'There are changes not undone yet: without the history you will not be able to undo them.') }
        if (Confirm-Action (L '¿Borrar los datos de la versión PowerShell?' 'Delete the PowerShell edition data?')) {
            foreach ($f in $files) { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue }
            if (-not (Get-ChildItem -LiteralPath $script:DataDir -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $script:DataDir -Force -ErrorAction SilentlyContinue }
            Write-Ok (L 'Borrado.' 'Deleted.'); Wait-Key
        }
    }
}
#endregion
