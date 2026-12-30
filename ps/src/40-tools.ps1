
#region Limpieza / Cleanup
function Resolve-CleanFolders($target) {
    $out = @()
    foreach ($f in @($target.folders)) {
        $p = [Environment]::ExpandEnvironmentVariables($f)
        if ($p.Contains('*')) { $out += @(Get-Item -Path $p -Force -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer } | ForEach-Object { $_.FullName }) }
        elseif (Test-Path -LiteralPath $p) { $out += $p }
    }
    $out
}

# Runs in another runspace (see Invoke-Spin): only cmdlets, no functions from this script.
$script:CleanWork = {
    param($folders, $pattern, $recursive, $minAgeHours, [bool]$delete)
    $limit = (Get-Date).AddHours(-[double]$minAgeHours)
    $bytes = 0L; $files = 0; $skipped = 0
    foreach ($dir in $folders) {
        $items = if ($recursive) { Get-ChildItem -LiteralPath $dir -Filter $pattern -File -Recurse -Force -ErrorAction SilentlyContinue }
                 else { Get-ChildItem -LiteralPath $dir -Filter $pattern -File -Force -ErrorAction SilentlyContinue }
        foreach ($f in $items) {
            if ($minAgeHours -gt 0 -and $f.LastWriteTime -gt $limit) { continue }
            if ($delete) {
                try { $len = $f.Length; [IO.File]::Delete($f.FullName); $bytes += $len; $files++ } catch { $skipped++ }
            } else { $bytes += $f.Length; $files++ }
        }
        if ($delete -and $recursive) {
            Get-ChildItem -LiteralPath $dir -Directory -Recurse -Force -ErrorAction SilentlyContinue | Sort-Object { $_.FullName.Length } -Descending |
                ForEach-Object { try { if (-not (Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction Stop)) { [IO.Directory]::Delete($_.FullName) } } catch { } }
        }
    }
    [pscustomobject]@{ Bytes = $bytes; Files = $files; Skipped = $skipped }
}
#endregion

#region Programas / Programs
function Get-InstalledPrograms {
    $roots = @(
        @('HKLM', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'),
        @('HKLM', 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'),
        @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Uninstall'))
    $list = @(); $seen = @{}
    foreach ($r in $roots) {
        foreach ($k in (Get-RegNames $r[0] $r[1] -SubKeys)) {
            $path = $r[1] + '\' + $k
            $get = { param($n) $v = Get-RegValue $r[0] $path $n; if ($v) { $v.Data } else { '' } }
            $name = & $get 'DisplayName'
            if (-not $name) { continue }
            if ((& $get 'SystemComponent') -eq '1' -or (& $get 'ParentKeyName') -or $name -match '\(KB\d+\)|^Update for|^Security Update') { continue }
            $key = $name + '|' + (& $get 'DisplayVersion')
            if ($seen.ContainsKey($key)) { continue }
            $seen[$key] = $true
            $loc = & $get 'InstallLocation'; $un = & $get 'UninstallString'
            $size = & $get 'EstimatedSize'
            $list += [pscustomobject]@{
                Name = $name; Publisher = (& $get 'Publisher'); Version = (& $get 'DisplayVersion'); Folder = $loc.Trim('"')
                SizeKb = $(if ($size -match '^\d+$') { [int64]$size } else { 0 }); Uninstall = $un; Quiet = (& $get 'QuietUninstallString')
                Hive = $r[0]; Key = $path
                IsGame = ("$loc $un" -match 'steamapps\\common|steam://uninstall|Epic Games|Riot Games|Riot Client|EA Games|Origin Games|Ubisoft Game Launcher\\games|Battle\.net|GOG Galaxy\\Games' -and $name -notmatch '^(Steam|Epic Games Launcher|Riot Client|EA app|Ubisoft Connect|Battle\.net|GOG GALAXY)$')
                IsRuntime = ($name -match 'Microsoft Visual C\+\+ \d{4}|Microsoft \.NET|Windows SDK|Microsoft Edge WebView2|^Microsoft Update Health Tools')
            }
        }
    }
    @($list | Sort-Object Name)
}

function Get-UninstallCommand($p) {
    if ($p.Quiet) { return @{ Cmd = $p.Quiet; Silent = $true } }
    if ($p.Uninstall -match 'msiexec' -and $p.Uninstall -match '(\{[0-9A-Fa-f\-]{36}\})') { return @{ Cmd = "msiexec.exe /x $($Matches[1]) /qn /norestart"; Silent = $true } }
    @{ Cmd = $p.Uninstall; Silent = $false }
}

# Folders that are never offered as leftovers, even when a program points at them.
function Get-ProtectedRoots {
    $u = $env:USERPROFILE
    @($env:SystemRoot, $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:CommonProgramFiles, ${env:CommonProgramFiles(x86)}, $env:ProgramData,
      "$env:ProgramData\Microsoft", $env:APPDATA, "$env:APPDATA\Microsoft", $env:LOCALAPPDATA, "$env:LOCALAPPDATA\Microsoft", "$env:LOCALAPPDATA\Packages",
      "$env:LOCALAPPDATA\Temp", "$u\AppData\LocalLow", $u, (Split-Path $u), [Environment]::GetFolderPath('MyDocuments'), [Environment]::GetFolderPath('Desktop'),
      $env:SystemDrive + '\') | Where-Object { $_ } | ForEach-Object { $_.TrimEnd('\').ToLowerInvariant() }
}

# Only high-confidence leftovers: the program's own folder, its orphan uninstall entry and shortcuts into that folder.
function Find-Leftovers($p) {
    $out = @()
    $prot = Get-ProtectedRoots
    $folder = if ($p.Folder) { [Environment]::ExpandEnvironmentVariables($p.Folder).TrimEnd('\') } else { '' }
    $folderOk = $folder -and (Test-Path -LiteralPath $folder) -and ($prot -notcontains $folder.ToLowerInvariant()) -and ($folder.Split('\').Count -ge 3)
    if ($folderOk) {
        $others = Get-InstalledPrograms | Where-Object { $_.Key -ne $p.Key -and $_.Folder -and $_.Folder.TrimEnd('\') -like "$folder*" }
        if (-not $others) {
            $size = (Get-ChildItem -LiteralPath $folder -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
            $out += [pscustomobject]@{ Kind = 'folder'; Path = $folder; Bytes = [int64]$size }
        }
    }
    if (Test-RegKey $p.Hive $p.Key) { $out += [pscustomobject]@{ Kind = 'key'; Path = "$($p.Hive)\$($p.Key)"; Bytes = 0 } }
    if ($folderOk) {
        $shell = New-Object -ComObject WScript.Shell
        foreach ($d in @([Environment]::GetFolderPath('StartMenu'), [Environment]::GetFolderPath('CommonStartMenu'), [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('CommonDesktopDirectory'))) {
            if (-not $d -or -not (Test-Path -LiteralPath $d)) { continue }
            foreach ($l in Get-ChildItem -LiteralPath $d -Filter *.lnk -Recurse -ErrorAction SilentlyContinue) {
                try { if ($shell.CreateShortcut($l.FullName).TargetPath -like "$folder\*") { $out += [pscustomobject]@{ Kind = 'shortcut'; Path = $l.FullName; Bytes = $l.Length } } } catch { }
            }
        }
    }
    $out
}

function Remove-Leftover($l) {
    if ($l.Kind -eq 'key') {
        # Exported to a .reg first, so the key can be brought back by double-clicking it.
        $dir = Get-DataPath 'backups'
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        $file = Join-Path $dir ('{0}-{1}.reg' -f (Get-Date -Format 'yyyyMMdd-HHmmss'), ($l.Path.Split('\')[-1] -replace '[^\w\.-]', '_'))
        $r = Invoke-Exe 'reg.exe' "export `"$($l.Path)`" `"$file`" /y" 60
        if (-not $r.Ok) { throw "reg export: $($r.Err)" }
        $hive, $rest = $l.Path.Split('\', 2)
        Remove-RegKeyTree $hive $rest
        return
    }
    # Files and folders go to the Recycle Bin, so they can be restored from there.
    # AllDialogs: with OnlyErrorDialogs Windows deletes for good, without asking, whatever does not fit in it.
    Add-Type -AssemblyName Microsoft.VisualBasic
    if ($l.Kind -eq 'folder') { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($l.Path, 'AllDialogs', 'SendToRecycleBin') }
    else { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($l.Path, 'AllDialogs', 'SendToRecycleBin') }
}
#endregion

#region Programas de inicio / Startup programs
$script:ApprovedBase = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\'
function Get-StartupItems {
    $items = @()
    $runs = @(
        @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Run', 'HKCU', 'Run', $false),
        @('HKLM', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM', 'Run', $true),
        @('HKLM', 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'HKLM', 'Run32', $true))
    foreach ($r in $runs) {
        foreach ($n in (Get-RegNames $r[0] $r[1])) {
            if (-not $n) { continue }
            $v = Get-RegValue $r[0] $r[1] $n
            if (-not $v -or -not $v.Data.Trim()) { continue }
            $items += [pscustomobject]@{ Name = $n; Command = $v.Data; Where = "$($r[0])\...\Run"; AHive = $r[2]; AKey = $script:ApprovedBase + $r[3]; AllUsers = $r[4] }
        }
    }
    foreach ($f in @(@([Environment]::GetFolderPath('Startup'), 'HKCU', $false), @([Environment]::GetFolderPath('CommonStartup'), 'HKLM', $true))) {
        if (-not $f[0] -or -not (Test-Path -LiteralPath $f[0])) { continue }
        foreach ($file in Get-ChildItem -LiteralPath $f[0] -File -Force -ErrorAction SilentlyContinue) {
            if ($file.Name -eq 'desktop.ini') { continue }
            $items += [pscustomobject]@{ Name = $file.Name; Command = $file.FullName; Where = (L 'Carpeta Inicio' 'Startup folder'); AHive = $f[1]; AKey = $script:ApprovedBase + 'StartupFolder'; AllUsers = $f[2] }
        }
    }
    foreach ($i in $items) {
        $v = Get-RegValue $i.AHive $i.AKey $i.Name
        # Even first byte = enabled (02, 06), odd = disabled (03, 07); no value means enabled.
        $en = $true
        if ($v -and $v.Kind -eq 'Binary' -and $v.Data.Length -ge 2) { $en = ([Convert]::ToByte($v.Data.Substring(0, 2), 16) -band 1) -eq 0 }
        $i | Add-Member -NotePropertyName Enabled -NotePropertyValue $en
    }
    @($items | Sort-Object Name)
}
# The same flag Task Manager writes, so it shows the same state there.
function Set-StartupEnabled($i, [bool]$enabled) {
    $bytes = New-Object byte[] 12
    $bytes[0] = if ($enabled) { 2 } else { 3 }
    if (-not $enabled) { [BitConverter]::GetBytes([DateTime]::UtcNow.ToFileTimeUtc()).CopyTo($bytes, 4) }
    Set-RegValue $i.AHive $i.AKey $i.Name 'Binary' (([BitConverter]::ToString($bytes)).Replace('-', ''))
    $i.Enabled = $enabled
}
#endregion

#region DNS
function Get-ActiveAdapters {
    # Only adapters with an IP stack: some VMs show a "physical" accelerated adapter the DNS client does not know.
    $known = @(Get-DnsClient -ErrorAction SilentlyContinue | ForEach-Object { [int]$_.InterfaceIndex })
    @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' -and $known -contains [int]$_.ifIndex } | ForEach-Object {
        $v4 = @((Get-DnsClientServerAddress -InterfaceIndex $_.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses)
        $v6 = @((Get-DnsClientServerAddress -InterfaceIndex $_.ifIndex -AddressFamily IPv6 -ErrorAction SilentlyContinue).ServerAddresses)
        $ns = Get-RegValue 'HKLM' ("SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\" + $_.InterfaceGuid) 'NameServer'
        [pscustomobject]@{ Index = $_.ifIndex; Name = $_.Name; Guid = $_.InterfaceGuid; V4 = $v4; V6 = $v6; Automatic = (-not $ns -or -not $ns.Data.Trim()) }
    })
}
function Get-DnsMatch($servers) {
    foreach ($p in $script:D.dns) { if (@($p.v4 | Where-Object { $servers -notcontains $_ }).Count -eq 0) { return $p } }
    $null
}
# The DNS client can briefly not see an adapter (seen on Hyper-V right after a change): retry a few times.
function Invoke-DnsSet([int]$index, [string[]]$servers) {
    for ($i = 1; ; $i++) {
        try {
            if ($servers -and $servers.Count) { Set-DnsClientServerAddress -InterfaceIndex $index -ServerAddresses $servers -ErrorAction Stop }
            else { Set-DnsClientServerAddress -InterfaceIndex $index -ResetServerAddresses -ErrorAction Stop }
            return
        } catch { if ($i -ge 5) { throw }; Start-Sleep -Milliseconds (400 * $i) }
    }
}
function Set-AdapterDns($a, $provider) {
    $backupPath = Get-DataPath 'ps-dns-backup.json'
    if (-not (Test-Path -LiteralPath $backupPath)) {
        $b = @(Get-ActiveAdapters | ForEach-Object { @{ index = $_.Index; guid = [string]$_.Guid; automatic = $_.Automatic; v4 = @($_.V4); v6 = @($_.V6) } })
        Write-JsonFile 'ps-dns-backup.json' @{ adapters = $b }
    }
    Invoke-DnsSet $a.Index ([string[]](@($provider.v4) + @($provider.v6) | Where-Object { $_ }))
    Clear-DnsClientCache -ErrorAction SilentlyContinue
}
# Back to the DNS each adapter had before the first change. The backup is kept if anything fails.
function Restore-Dns {
    $b = Read-JsonFile 'ps-dns-backup.json'
    if (-not $b) { return $false }
    $ok = $true
    foreach ($a in @($b.adapters)) {
        $ad = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { [string]$_.InterfaceGuid -eq $a.guid } | Select-Object -First 1
        if (-not $ad) { continue }
        $want = @(@($a.v4) + @($a.v6) | Where-Object { $_ })
        try {
            if ($a.automatic) { $want = @() }
            Invoke-DnsSet $ad.ifIndex ([string[]]$want)
        } catch {
            # Some adapters report an error even when the change went through: trust the state read back.
            $now = @(Get-ActiveAdapters) | Where-Object { [string]$_.Guid -eq $a.guid } | Select-Object -First 1
            $same = $now -and ($now.Automatic -eq [bool]$a.automatic) -and (($now.V4 -join ',') -eq (@($a.v4) -join ','))
            if (-not $same) { $ok = $false; $script:DnsError = "$($ad.Name): $($_.Exception.Message)" }
        }
    }
    Clear-DnsClientCache -ErrorAction SilentlyContinue
    if ($ok) { Remove-Item -LiteralPath (Get-DataPath 'ps-dns-backup.json') -Force }
    $ok
}
function Measure-DnsLatency([string]$server) {
    $times = @()
    foreach ($d in @('www.microsoft.com', 'www.wikipedia.org', 'www.bing.com')) {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        try { Resolve-DnsName -Name $d -Server $server -DnsOnly -NoHostsFile -QuickTimeout -ErrorAction Stop | Out-Null; $times += $sw.Elapsed.TotalMilliseconds } catch { }
    }
    if ($times.Count -eq 0) { return $null }
    [math]::Round((@($times | Sort-Object))[[int][math]::Floor($times.Count / 2)])
}
#endregion

#region Mediciones / Measurements
function Get-Sample {
    $cpu = (Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -Property PercentProcessorTime).PercentProcessorTime
    $os = Get-CimInstance Win32_OperatingSystem -Property TotalVisibleMemorySize, FreePhysicalMemory
    $mem = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -Property CommittedBytes
    $sys = Get-CimInstance Win32_PerfFormattedData_PerfOS_System -Property Processes, Threads
    [pscustomobject]@{
        cpu = [double]$cpu; memMb = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1KB)
        commitMb = [math]::Round($mem.CommittedBytes / 1MB); processes = [int]$sys.Processes; threads = [int]$sys.Threads
    }
}
$script:Metrics = @(
    @{ Id = 'cpu'; Es = 'CPU en uso (%)'; En = 'CPU in use (%)' },
    @{ Id = 'memMb'; Es = 'Memoria en uso (MB)'; En = 'Memory in use (MB)' },
    @{ Id = 'commitMb'; Es = 'Memoria comprometida (MB)'; En = 'Committed memory (MB)' },
    @{ Id = 'processes'; Es = 'Procesos'; En = 'Processes' },
    @{ Id = 'threads'; Es = 'Hilos'; En = 'Threads' })

function Invoke-Measure([int]$seconds) {
    $samples = @()
    for ($s = 1; $s -le $seconds; $s++) {
        $t = [Diagnostics.Stopwatch]::StartNew()
        $samples += Get-Sample
        if ($script:Interactive) { Write-Host ("`r  {0} {1} {2} s   " -f $script:Spin[$s % 4], (L 'Midiendo, quedan' 'Measuring,'), ($seconds - $s)) -NoNewline -ForegroundColor Cyan }
        $wait = 1000 - [int]$t.ElapsedMilliseconds
        if ($wait -gt 0 -and $s -lt $seconds) { Start-Sleep -Milliseconds $wait }
    }
    Clear-SpinLine
    $m = [ordered]@{ at = (Get-Date).ToUniversalTime().ToString('o'); seconds = $seconds }
    foreach ($x in $script:Metrics) {
        $vals = @($samples | ForEach-Object { $_.($x.Id) })
        # Processes and threads are counts: no decimals.
        $m[$x.Id] = [math]::Round(($vals | Measure-Object -Average).Average, $(if ($x.Id -in 'processes', 'threads') { 0 } else { 1 }))
        $m[$x.Id + 'Peak'] = ($vals | Measure-Object -Maximum).Maximum
    }
    $all = @(Read-JsonFile 'ps-measurements.json' | ForEach-Object { $_ })
    # Measurements older than 7 days are dropped, like in the .exe.
    $limit = (Get-Date).ToUniversalTime().AddDays(-7)
    $all = @($all | Where-Object { $_ -and ([datetime]$_.at).ToUniversalTime() -gt $limit }) + @([pscustomobject]$m)
    Write-JsonFile 'ps-measurements.json' $all
    [pscustomobject]$m
}
#endregion

#region Modo juego / Game mode
function Start-GameMode([string[]]$closeExes) {
    $s = [ordered]@{ started = (Get-Date).ToUniversalTime().ToString('o'); previousScheme = (Get-ActiveScheme); schemeChanged = $false; updatesPaused = $false; previousPause = @{}; closed = @() }
    if ($s.previousScheme -ne $script:D.highPerformance) { $s.schemeChanged = (Invoke-Exe 'powercfg' "/setactive $($script:D.highPerformance)" 30).Ok }
    try {
        foreach ($n in $script:D.pauseNames) { $v = Get-RegValue 'HKLM' $script:D.wuKey $n; $s.previousPause[$n] = $(if ($v) { $v.Data }) }
        $now = (Get-Date).ToUniversalTime()
        $start = $now.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'"); $end = $now.AddDays(1).ToString("yyyy-MM-dd'T'HH:mm:ss'Z'")
        foreach ($n in $script:D.pauseNames) { Set-RegValue 'HKLM' $script:D.wuKey $n 'String' $(if ($n -like '*Start*') { $start } else { $end }) }
        $s.updatesPaused = $true
    } catch { $s.previousPause = @{} }
    foreach ($exe in $closeExes) {
        if (-not ($script:D.backgroundApps | Where-Object { $_.exe -eq $exe })) { continue }
        if ((Invoke-Exe 'taskkill' "/im `"$exe`" /t /f" 30).Ok) { $s.closed += $exe }
    }
    Write-JsonFile 'ps-gamemode.json' $s
    [pscustomobject]$s
}
function Stop-GameMode {
    $s = Read-JsonFile 'ps-gamemode.json'
    if (-not $s) { return $false }
    if ($s.schemeChanged -and $s.previousScheme) { Invoke-Exe 'powercfg' "/setactive $($s.previousScheme)" 30 | Out-Null }
    if ($s.updatesPaused) {
        foreach ($n in $script:D.pauseNames) {
            $old = $s.previousPause.$n
            if ($null -eq $old) { Remove-RegValue 'HKLM' $script:D.wuKey $n } else { Set-RegValue 'HKLM' $script:D.wuKey $n 'String' $old }
        }
    }
    Remove-Item -LiteralPath (Get-DataPath 'ps-gamemode.json') -Force
    $true
}
function Get-RunningBackgroundApps {
    $names = @{}
    foreach ($p in Get-Process -ErrorAction SilentlyContinue) { $names[$p.ProcessName + '.exe'] = $true }
    $seen = @{}
    @($script:D.backgroundApps | Where-Object { $names.ContainsKey($_.exe) -and -not $seen.ContainsKey($_.name) } | ForEach-Object { $seen[$_.name] = $true; $_ })
}
#endregion

#region Windows Update en pausa / paused
function Get-PausedUntil {
    $v = Get-RegValue 'HKLM' $script:D.wuKey 'PauseUpdatesExpiryTime'
    if (-not $v) { return $null }
    $d = [datetime]::MinValue
    if (-not [datetime]::TryParse($v.Data, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]'AdjustToUniversal, AssumeUniversal', [ref]$d)) { return $null }
    if ($d -gt (Get-Date).ToUniversalTime()) { $d } else { $null }
}
function Set-UpdatePause([datetime]$untilUtc) {
    $now = (Get-Date).ToUniversalTime()
    $max = $now.AddDays($script:D.maxPauseDays)
    if ($untilUtc -gt $max) { $untilUtc = $max }
    $days = [int][math]::Ceiling(($untilUtc - $now).TotalDays)
    Set-RegValue 'HKLM' $script:D.wuKey 'FlightSettingsMaxPauseDays' 'DWord' ([string][math]::Max($days, 35))
    $s = $now.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'"); $e = $untilUtc.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'")
    foreach ($n in $script:D.pauseNames) { Set-RegValue 'HKLM' $script:D.wuKey $n 'String' $(if ($n -like '*Start*') { $s } else { $e }) }
}
function Resume-Updates {
    foreach ($n in @($script:D.pauseNames) + 'FlightSettingsMaxPauseDays') { Remove-RegValue 'HKLM' $script:D.wuKey $n }
}
#endregion

#region Zona avanzada / Risk zone
# The same scripts as the .exe and scripts/ in the repository, run in Windows PowerShell.
function Invoke-RiskScript([string]$script) { Invoke-WinPS $script 900 }
#endregion
