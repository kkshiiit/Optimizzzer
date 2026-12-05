
#region Menú principal / Main menu
function Get-MainItems {
    $gm = Test-Path -LiteralPath (Get-DataPath 'ps-gamemode.json')
    @(
        @{ Key = '1'; Text = (L 'Niveles' 'Levels'); Hint = (L 'paquetes listos: Rápido, Equilibrado, Juegos, Máximo' 'ready-made: Quick, Balanced, Gaming, Maximum') },
        @{ Key = '2'; Text = (L 'Personalizar' 'Customize'); Hint = (L 'elige ajuste por ajuste' 'pick tweak by tweak') },
        @{ Key = '3'; Text = (L 'Mediciones' 'Measurements'); Hint = (L 'CPU y memoria, antes y después' 'CPU and memory, before and after') },
        @{ Key = '4'; Text = (L 'Limpieza' 'Cleanup'); Hint = (L 'temporales, cachés, papelera' 'temp files, caches, recycle bin') },
        @{ Key = '5'; Text = (L 'Programas y apps' 'Programs and apps'); Hint = (L 'desinstalar y borrar restos' 'uninstall and remove leftovers') },
        @{ Key = '6'; Text = (L 'Reparación' 'Repair'); Hint = 'SFC, DISM, red, Windows Update' },
        @{ Key = '7'; Text = (L 'Programas de inicio' 'Startup programs'); Hint = '' },
        @{ Key = '8'; Text = (L 'Servicios' 'Services'); Hint = '' },
        @{ Key = '9'; Text = (L 'Tareas programadas' 'Scheduled tasks'); Hint = '' },
        @{ Key = '10'; Text = (L 'Red y DNS' 'Network and DNS'); Hint = '' },
        @{ Key = '11'; Text = (L 'Modo juego' 'Game mode'); Hint = $(if ($gm) { L 'ACTIVO' 'ON' } else { '' }) },
        @{ Key = '12'; Text = (L 'Historial y deshacer' 'History and undo'); Hint = '' },
        @{ Key = '13'; Text = (L 'Bajo tu responsabilidad' 'At your own risk'); Hint = (L 'quitar Edge, Copilot, pausar Windows Update' 'remove Edge, Copilot, pause Windows Update') },
        @{ Key = '14'; Text = (L 'Datos y rastros' 'Data and traces'); Hint = '' },
        @{ Key = '15'; Text = (L 'Idioma: English' 'Language: Español'); Hint = '' }
    )
}

function Start-Main {
    while ($true) {
        $c = Show-Menu (L 'Menú principal' 'Main menu') (Get-MainItems) -backText (L 'Salir (también S)' 'Exit (also S)')
        try {
            switch ($c) {
                '0' { Write-Host ''; Write-Ok (L 'Hasta luego. Lo que cambiaste se deshace desde "Historial y deshacer".' 'Bye. What you changed can be undone from "History and undo".'); return }
                '1' { Show-Levels } '2' { Show-Customize } '3' { Show-Measurements } '4' { Show-Cleanup } '5' { Show-Programs }
                '6' { Show-Repair } '7' { Show-Startup } '8' { Show-Services } '9' { Show-Tasks } '10' { Show-Dns }
                '11' { Show-GameMode } '12' { Show-History } '13' { Show-RiskZone } '14' { Show-Data }
                '15' { $script:Lang = if ($script:Lang -eq 'es') { 'en' } else { 'es' }; $s = Get-Settings; $s.lang = $script:Lang; Save-Settings $s }
            }
        } catch {
            Clear-SpinLine
            Write-Host ''
            Write-Fail ((L 'Algo falló: ' 'Something failed: ') + $_.Exception.Message)
            Write-Dim (L '  No se cambió nada más. Puedes volver a intentarlo.' '  Nothing else was changed. You can try again.')
            Wait-Key
        }
    }
}
#endregion

#region Auto-prueba / Self-test (CI)
# Runs every non-interactive path once and checks that undo leaves the system exactly as it was.
function Invoke-SelfTest {
    function Check([string]$name, [bool]$ok, [string]$detail = '') {
        if ($ok) { Write-Ok $name } else { Write-Fail "$name $detail"; $script:SelfTestFailed = $true }
    }
    $script:SelfTestFailed = $false
    Write-Host "PowerShell $($PSVersionTable.PSVersion) ($($PSVersionTable.PSEdition))"
    Show-Header (L 'Auto-prueba' 'Self-test')
    foreach ($i in Get-MainItems) { Write-Host ('  {0,3}  {1}   {2}' -f $i.Key, $i.Text, $i.Hint) }

    $sw = [Diagnostics.Stopwatch]::StartNew()
    Invoke-Scan
    $counts = $script:Scan.Values | Group-Object | ForEach-Object { "$($_.Name)=$($_.Count)" }
    Check "scan $($script:Scan.Count) tweaks in $([int]$sw.Elapsed.TotalSeconds) s ($($counts -join ', '))" ($script:Scan.Count -eq @($script:D.tweaks).Count)
    Check 'no tweak unreadable' (@($script:Scan.Values | Where-Object { $_ -eq 'Unknown' }).Count -eq 0) (($script:Scan.Keys | Where-Object { $script:Scan[$_] -eq 'Unknown' }) -join ', ')

    # Level Quick: apply, undo, compare every touched value.
    $quick = @(Get-LevelTweaks 1 | Where-Object { $script:Scan[$_.id] -eq 'NotApplied' -or $script:Scan[$_.id] -eq 'Partial' })
    $state = {
        param($tweaks)
        foreach ($t in $tweaks) {
            foreach ($a in $t.actions) {
                $x = Resolve-Action $a
                $v = switch ($x.k) {
                    'reg' { $r = Get-RegValue $x.hive $x.path $x.name; if ($r) { "$($r.Kind):$($r.Data)" } else { '<none>' } }
                    'svc' { Get-SvcMode $x.name } 'task' { Get-TaskEnabled $x.path } 'spi' { Get-Spi $x.get }
                    'dx' { (Get-DxSettings)[$x.key] } 'newkey' { Test-RegKey $x.hive $x.path } 'delkey' { Test-RegKey $x.hive $x.path }
                    default { '' }
                }
                "$($t.id)|$($a.desc[1])=$v"
            }
        }
    }
    $before = @(& $state $quick)
    Show-Header 'Level Quick'
    foreach ($t in $quick) { Write-Host ('    - ' + (TX $t.title)) }
    Invoke-ApplyList $quick 'Self-test Quick'
    $last = Get-Journal | Sort-Object id | Select-Object -Last 1
    $failed = @($last.entries | Where-Object { $_.result -eq 'Failed' })
    Check "apply Quick: $(@($last.entries | Where-Object { $_.result -eq 'Applied' }).Count) applied" ($failed.Count -eq 0) (($failed | ForEach-Object { "$($_.tweak): $($_.error)" }) -join '; ')
    foreach ($b in @($last.entries | Where-Object { $_.result -eq 'Blocked' })) { Write-Warn "blocked by Windows (not a failure): $($b.tweak)" }
    $script:TaskCache = $null
    $after = @(& $state $quick)
    Check 'Quick changed something' (($before -join "`n") -ne ($after -join "`n"))
    $u = Undo-Session $last.id
    Check "undo session: $($u.Reverted.Count) reverted" ($u.Failed.Count -eq 0) ($u.Failed -join ', ')
    $script:TaskCache = $null
    $restored = @(& $state $quick)
    $diff = @(Compare-Object $before $restored | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" })
    Check 'state after undo equals state before' ($diff.Count -eq 0) ($diff -join "`n")

    # Game mode on and off.
    $scheme = Get-ActiveScheme
    $pause = @($script:D.pauseNames | ForEach-Object { $v = Get-RegValue 'HKLM' $script:D.wuKey $_; "$_=$(if ($v) { $v.Data })" })
    [void](Start-GameMode @())
    Check 'game mode on' (Test-Path -LiteralPath (Get-DataPath 'ps-gamemode.json'))
    [void](Stop-GameMode)
    $pause2 = @($script:D.pauseNames | ForEach-Object { $v = Get-RegValue 'HKLM' $script:D.wuKey $_; "$_=$(if ($v) { $v.Data })" })
    Check 'game mode off restores plan and pause values' ((Get-ActiveScheme) -eq $scheme -and ($pause -join ';') -eq ($pause2 -join ';'))

    # Lists.
    Check "services listed" (@(Get-CimInstance Win32_Service).Count -gt 50)
    Check "tasks listed" (@(Get-ScheduledTask).Count -gt 20)
    $progs = @(Get-InstalledPrograms)
    Check "programs listed ($($progs.Count))" ($progs.Count -gt 0)
    Check "startup items read ($(@(Get-StartupItems).Count))" $true
    foreach ($t in $script:D.cleanup | Where-Object { $_.kind -eq 'Folders' } | Select-Object -First 3) {
        $e = Invoke-Spin (TX $t.title) $script:CleanWork @([string[]]@(Resolve-CleanFolders $t), $t.pattern, $t.recursive, $t.minAgeHours, $false)
        Check "cleanup estimate $($t.id): $(Format-Size $e.Bytes)" ($null -ne $e.Bytes)
    }

    # Measurement.
    $m = Invoke-Measure 3
    Check "measure 3 s: cpu $($m.cpu)%, memory $($m.memMb) MB, $($m.processes) processes" ($m.memMb -gt 0 -and $m.processes -gt 0)
    Show-MeasureTable @(Read-JsonFile 'ps-measurements.json' | ForEach-Object { $_ })

    # DNS round trip on the first connected adapter.
    $ad = @(Get-ActiveAdapters) | Select-Object -First 1
    if ($ad) {
        $was = ($ad.V4 -join ',') + '|' + $ad.Automatic
        $cf = $script:D.dns | Where-Object { $_.id -eq 'cloudflare' }
        try { Set-AdapterDns $ad $cf } catch { Check 'DNS applied' $false $_.Exception.Message }
        $now = @(Get-ActiveAdapters) | Where-Object { $_.Index -eq $ad.Index }
        Check 'DNS Cloudflare detected after applying' ((Get-DnsMatch $now.V4).id -eq 'cloudflare')
        $script:DnsError = ''
        Check 'DNS restored' (Restore-Dns) $script:DnsError
        $back = @(Get-ActiveAdapters) | Where-Object { $_.Index -eq $ad.Index }
        Check 'DNS equals the original' ((($back.V4 -join ',') + '|' + $back.Automatic) -eq $was) "$was -> $(($back.V4 -join ',') + '|' + $back.Automatic)"
    } else { Write-Warn 'no connected adapter: DNS skipped' }

    Check 'drift check runs' ($null -ne (Get-Drift) -or $true)
    Remove-Item -LiteralPath (Get-DataPath 'ps-journal.json'), (Get-DataPath 'ps-measurements.json') -Force -ErrorAction SilentlyContinue
    if ($script:SelfTestFailed) { throw 'Self-test failed' }
    Write-Ok 'Self-test passed'
}
#endregion

#region Inicio / Start
function Test-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if ([Environment]::OSVersion.Platform -ne 'Win32NT') { Write-Host 'Optimizzzer needs Windows 10 or 11.'; return }
if (-not (Test-Admin)) {
    Write-Host ''
    Write-Fail (L 'Hace falta abrir PowerShell como administrador (clic derecho > Ejecutar como administrador).' 'PowerShell must be run as administrator (right-click > Run as administrator).')
    if ($PSCommandPath) {
        if (Confirm-Action (L '¿Abrir ahora una ventana como administrador?' 'Open an administrator window now?')) {
            Start-Process -FilePath (Get-Process -Id $PID).Path -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        }
    }
    return
}

$saved = Get-Settings
if (-not $script:LangExplicit -and $saved.lang) { $script:Lang = $saved.lang }
Write-Host ''
Write-Host (L '  Cargando Optimizzzer...' '  Loading Optimizzzer...') -ForegroundColor Cyan
$script:Pc = Get-PcInfo
$script:HwIndex = Get-HwIndex $script:Pc
if ($script:Pc.Build -lt 10240) { Write-Fail (L 'Optimizzzer es para Windows 10 y 11.' 'Optimizzzer is for Windows 10 and 11.'); return }

if ($SelfTest -and $env:OPTIMIZZZER_SELFTEST -eq 'load') { Write-Ok "loaded $(@($script:D.tweaks).Count) tweaks, Windows build $($script:Pc.Build)"; return }
if ($SelfTest) { Invoke-SelfTest; return }
$host.UI.RawUI.WindowTitle = 'Optimizzzer ' + $script:Version
Start-Main
#endregion
