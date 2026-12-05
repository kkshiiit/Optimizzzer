
#region Idioma / Language
$script:LangExplicit = [bool]$Lang
if (-not $Lang) { $Lang = if ((Get-Culture).TwoLetterISOLanguageName -eq 'es') { 'es' } else { 'en' } }
$script:Lang = $Lang
function L([string]$es, [string]$en) { if ($script:Lang -eq 'es') { $es } else { $en } }
# Text pairs from the data block are [es, en] arrays.
function TX($pair) { if ($null -eq $pair) { '' } elseif ($script:Lang -eq 'es') { [string]$pair[0] } else { [string]$pair[1] } }
#endregion

#region Datos en disco / Files on disk
# Everything this script writes lives here, next to the .exe's own data, and can be deleted from "Data and traces".
$script:DataDir = Join-Path $env:ProgramData 'Optimizzzer'
function Get-DataPath([string]$name) { Join-Path $script:DataDir $name }

function Read-JsonFile([string]$name) {
    $p = Get-DataPath $name
    if (-not (Test-Path -LiteralPath $p)) {
        # A crash between writing the .tmp and renaming it leaves only the .tmp: it is complete, use it.
        if (Test-Path -LiteralPath ($p + '.tmp')) { Move-Item -LiteralPath ($p + '.tmp') -Destination $p -Force } else { return $null }
    }
    try { return ([IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) | ConvertFrom-Json) } catch { return $null }
}

function Write-JsonFile([string]$name, $obj) {
    if (-not (Test-Path -LiteralPath $script:DataDir)) { New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null }
    $p = Get-DataPath $name
    $json = ConvertTo-Json -InputObject $obj -Depth 30
    [IO.File]::WriteAllText($p + '.tmp', $json, (New-Object Text.UTF8Encoding($false)))
    # Written in full first, then swapped in, so a power cut never leaves half a journal.
    Move-Item -LiteralPath ($p + '.tmp') -Destination $p -Force
}

function Get-Settings {
    $s = Read-JsonFile 'ps-settings.json'
    if ($null -eq $s) { $s = [pscustomobject]@{ riskAccepted = $false; lang = '' } }
    $s
}
function Save-Settings($s) { Write-JsonFile 'ps-settings.json' $s }
#endregion

#region Procesos / Processes
function Invoke-Exe([string]$file, [string]$arguments, [int]$timeoutSec = 600) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = [Environment]::ExpandEnvironmentVariables($file)
    $psi.Arguments = [Environment]::ExpandEnvironmentVariables($arguments)
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($psi)
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($timeoutSec * 1000)) { try { $p.Kill() } catch { }; return [pscustomobject]@{ Code = -1; Out = ''; Err = 'timeout'; Ok = $false } }
    $p.WaitForExit()
    [pscustomobject]@{ Code = $p.ExitCode; Out = $outTask.Result; Err = $errTask.Result; Ok = ($p.ExitCode -eq 0) }
}

# Store app commands need Windows PowerShell's Appx module; from PowerShell 7 they run there.
function Invoke-WinPS([string]$script, [int]$timeoutSec = 300) {
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes("`$ProgressPreference='SilentlyContinue';" + $script))
    Invoke-Exe "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" ("-NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand " + $enc) $timeoutSec
}
#endregion

#region Equipo / This PC
function Get-PcInfo {
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $p = Get-ItemProperty -Path $cv
    $build = [int]$p.CurrentBuildNumber
    $os = Get-CimInstance Win32_OperatingSystem -Property Caption, TotalVisibleMemorySize
    $cpu = Get-CimInstance Win32_Processor -Property Name, NumberOfLogicalProcessors | Select-Object -First 1
    $gpus = @(Get-CimInstance Win32_VideoController -Property Name | ForEach-Object { $_.Name } | Where-Object { $_ })
    $laptop = $false
    try {
        $ch = (Get-CimInstance Win32_SystemEnclosure -Property ChassisTypes).ChassisTypes
        foreach ($c in $ch) { if (@(8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32) -contains [int]$c) { $laptop = $true } }
        if (-not $laptop -and (Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)) { $laptop = $true }
    } catch { }
    $ssd = $null
    try {
        $num = (Get-Partition -DriveLetter $env:SystemDrive.Substring(0, 1) -ErrorAction Stop | Get-Disk).Number
        $media = (Get-PhysicalDisk | Where-Object { [string]$_.DeviceId -eq [string]$num }).MediaType
        if ($media -eq 'SSD') { $ssd = $true } elseif ($media -eq 'HDD') { $ssd = $false }
    } catch { }
    $gpuText = ($gpus -join ' ')
    [pscustomobject]@{
        Build = $build; Ubr = [int]$p.UBR; IsWin11 = ($build -ge 22000)
        ProductName = ($os.Caption -replace '^Microsoft ', ''); DisplayVersion = [string]$p.DisplayVersion
        IsLaptop = $laptop; Ssd = $ssd
        Cpu = ([string]$cpu.Name).Trim(); Threads = [int]$cpu.NumberOfLogicalProcessors
        RamGb = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
        Gpus = $gpus
        HasNvidia = ($gpuText -match 'NVIDIA')
        HasAmd = ($gpuText -match 'AMD|Radeon')
    }
}

# Index into the hardware truth tables the generator exports (1 = laptop, 2 = SSD, 4 = NVIDIA, 8 = AMD).
function Get-HwIndex($pc) {
    $i = 0
    if ($pc.IsLaptop) { $i += 1 }
    if ($pc.Ssd -ne $false) { $i += 2 }
    if ($pc.HasNvidia) { $i += 4 }
    if ($pc.HasAmd) { $i += 8 }
    $i
}
function Test-Mask([int]$mask, [int]$idx) { ($mask -eq -1) -or (($mask -band (1 -shl $idx)) -ne 0) }
#endregion

#region Registro / Registry
function Get-RegBase([string]$hive) {
    $h = switch ($hive) { 'HKLM' { 'LocalMachine' } 'HKCU' { 'CurrentUser' } 'HKCR' { 'ClassesRoot' } default { 'Users' } }
    [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]$h, [Microsoft.Win32.RegistryView]::Registry64)
}

function Test-RegKey([string]$hive, [string]$path) {
    $b = Get-RegBase $hive
    try { $k = $b.OpenSubKey($path, $false); if ($k) { $k.Close(); return $true } return $false } catch { return $false } finally { $b.Close() }
}

# Returns @{ Kind; Data } with Data serialized like Core's RegValue.Serialize, or $null when the value is missing.
function Get-RegValue([string]$hive, [string]$path, [string]$name) {
    $b = Get-RegBase $hive
    try {
        $k = $b.OpenSubKey($path, $false)
        if (-not $k) { return $null }
        try {
            if (-not (@($k.GetValueNames()) -contains $name)) { return $null }
            $kind = $k.GetValueKind($name)
            $v = $k.GetValue($name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            switch ([string]$kind) {
                'DWord' { $d = [string][BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$v), 0) }
                'QWord' { $d = [string][BitConverter]::ToUInt64([BitConverter]::GetBytes([long]$v), 0) }
                'String' { $d = [string]$v }
                'ExpandString' { $d = [string]$v }
                'MultiString' { $d = (@($v) -join "`n") }
                default { $kind = 'Binary'; $d = if ($v) { ([BitConverter]::ToString([byte[]]$v)).Replace('-', '') } else { '' } }
            }
            return @{ Kind = [string]$kind; Data = $d }
        } finally { $k.Close() }
    } finally { $b.Close() }
}

function ConvertTo-RegData([string]$kind, [string]$data) {
    switch ($kind) {
        'DWord' { return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$data), 0) }
        'QWord' { return [BitConverter]::ToInt64([BitConverter]::GetBytes([uint64]$data), 0) }
        'MultiString' { if ($data.Length -eq 0) { return , [string[]]@() } return , [string[]]($data -split "`n") }
        'Binary' {
            $bytes = New-Object byte[] ($data.Length / 2)
            for ($i = 0; $i -lt $bytes.Length; $i++) { $bytes[$i] = [Convert]::ToByte($data.Substring($i * 2, 2), 16) }
            return , $bytes
        }
        default { return $data }
    }
}

function Set-RegValue([string]$hive, [string]$path, [string]$name, [string]$kind, [string]$data) {
    $b = Get-RegBase $hive
    try {
        $k = $b.CreateSubKey($path)
        try { $k.SetValue($name, (ConvertTo-RegData $kind $data), [Microsoft.Win32.RegistryValueKind]$kind) } finally { $k.Close() }
    } finally { $b.Close() }
}

function Remove-RegValue([string]$hive, [string]$path, [string]$name) {
    $b = Get-RegBase $hive
    try { $k = $b.OpenSubKey($path, $true); if ($k) { try { $k.DeleteValue($name, $false) } finally { $k.Close() } } } finally { $b.Close() }
}

function Remove-RegKeyTree([string]$hive, [string]$path) {
    $b = Get-RegBase $hive
    try { $b.DeleteSubKeyTree($path, $false) } finally { $b.Close() }
}

function New-RegKey([string]$hive, [string]$path) {
    $b = Get-RegBase $hive
    try { $b.CreateSubKey($path).Close() } finally { $b.Close() }
}

function Get-RegNames([string]$hive, [string]$path, [switch]$SubKeys) {
    $b = Get-RegBase $hive
    try {
        $k = $b.OpenSubKey($path, $false)
        if (-not $k) { return @() }
        try { if ($SubKeys) { return @($k.GetSubKeyNames()) } else { return @($k.GetValueNames()) } } finally { $k.Close() }
    } finally { $b.Close() }
}

# Windows protects some policy keys even from administrators: such a change is never offered.
function Test-RegWritable([string]$hive, [string]$path) {
    $b = Get-RegBase $hive
    try {
        $cur = $path
        while ($cur) {
            $k = $null
            try { $k = $b.OpenSubKey($cur, $true) } catch { return $false }
            if ($k) { $k.Close(); return $true }
            $i = $cur.LastIndexOf('\'); $cur = if ($i -lt 0) { '' } else { $cur.Substring(0, $i) }
        }
        return $true
    } finally { $b.Close() }
}

# The shallowest key along the path that does not exist yet, or $null when it all exists.
function Get-FirstMissingKey([string]$hive, [string]$path) {
    if (Test-RegKey $hive $path) { return $null }
    $cur = ''
    foreach ($p in $path.Split('\')) {
        $cur = if ($cur) { $cur + '\' + $p } else { $p }
        if (-not (Test-RegKey $hive $cur)) { return $cur }
    }
    $path
}

# Removes keys this script created, from the deepest up, but only while each one is empty.
function Remove-EmptyKeys([string]$hive, [string]$path, [string]$createdKey) {
    if (-not $createdKey) { return }
    $cur = $path
    while ($cur -and $cur.Length -ge $createdKey.Length -and $cur.StartsWith($createdKey, [StringComparison]::OrdinalIgnoreCase)) {
        if (Test-RegKey $hive $cur) {
            if ((Get-RegNames $hive $cur).Count -gt 0 -or (Get-RegNames $hive $cur -SubKeys).Count -gt 0) { return }
            Remove-RegKeyTree $hive $cur
        }
        $i = $cur.LastIndexOf('\'); $cur = if ($i -lt 0) { $null } else { $cur.Substring(0, $i) }
    }
}

function Export-RegTree([string]$hive, [string]$path, [string]$name) {
    $node = @{ name = $name; values = @(); children = @() }
    foreach ($v in (Get-RegNames $hive $path)) {
        $val = Get-RegValue $hive $path $v
        if ($val) { $node.values += @{ name = $v; kind = $val.Kind; data = $val.Data } }
    }
    foreach ($s in (Get-RegNames $hive $path -SubKeys)) { $node.children += , (Export-RegTree $hive ($path + '\' + $s) $s) }
    $node
}

function Import-RegTree([string]$hive, [string]$path, $node) {
    New-RegKey $hive $path
    foreach ($v in @($node.values)) { if ($v) { Set-RegValue $hive $path $v.name $v.kind $v.data } }
    foreach ($c in @($node.children)) { if ($c) { Import-RegTree $hive ($path + '\' + $c.name) $c } }
}
#endregion

#region Servicios / Services
$script:SvcBase = 'SYSTEM\CurrentControlSet\Services\'
function Get-SvcMode([string]$name) {
    $s = Get-RegValue 'HKLM' ($script:SvcBase + $name) 'Start'
    if (-not $s) { return $null }
    switch ([int]$s.Data) {
        0 { 'Boot' } 1 { 'System' }
        2 { $d = Get-RegValue 'HKLM' ($script:SvcBase + $name) 'DelayedAutostart'; if ($d -and [int]$d.Data -eq 1) { 'AutomaticDelayed' } else { 'Automatic' } }
        3 { 'Manual' } default { 'Disabled' }
    }
}

function Set-SvcMode([string]$name, [string]$mode) {
    $sc = @{ Automatic = 'auto'; AutomaticDelayed = 'delayed-auto'; Manual = 'demand'; Disabled = 'disabled'; System = 'system'; Boot = 'boot' }[$mode]
    $r = Invoke-Exe 'sc.exe' ("config `"$name`" start= $sc") 30
    if ($r.Ok -and (Get-SvcMode $name) -eq $mode) { return }
    # Some per-user and protected services refuse sc.exe but accept the registry write.
    $v = @{ Boot = 0; System = 1; Automatic = 2; AutomaticDelayed = 2; Manual = 3; Disabled = 4 }[$mode]
    Set-RegValue 'HKLM' ($script:SvcBase + $name) 'Start' 'DWord' ([string]$v)
    if ($mode -eq 'AutomaticDelayed') { Set-RegValue 'HKLM' ($script:SvcBase + $name) 'DelayedAutostart' 'DWord' '1' }
    elseif ($mode -eq 'Automatic') { Remove-RegValue 'HKLM' ($script:SvcBase + $name) 'DelayedAutostart' }
    if ((Get-SvcMode $name) -ne $mode) { throw "sc.exe config $name start= ${sc}: $($r.Out)$($r.Err)".Trim() }
}

function Test-SvcRunning([string]$name) {
    $s = Get-Service -Name $name -ErrorAction SilentlyContinue
    ($null -ne $s) -and ($s.Status -eq 'Running')
}
function Stop-Svc([string]$name) { try { Stop-Service -Name $name -Force -ErrorAction Stop } catch { } }
function Start-Svc([string]$name) { try { Start-Service -Name $name -ErrorAction Stop } catch { } }

function Get-ModeName([string]$m) {
    switch ($m) {
        'Automatic' { L 'Automático' 'Automatic' } 'AutomaticDelayed' { L 'Automático (retrasado)' 'Automatic (delayed)' }
        'Manual' { 'Manual' } 'Disabled' { L 'Deshabilitado' 'Disabled' } default { $m }
    }
}
#endregion

#region Tareas programadas / Scheduled tasks
$script:TaskCache = $null
function Get-TaskMap {
    if ($null -eq $script:TaskCache) {
        $script:TaskCache = @{}
        foreach ($t in @(Get-ScheduledTask -ErrorAction SilentlyContinue)) {
            $script:TaskCache[($t.TaskPath + $t.TaskName)] = ([string]$t.State -ne 'Disabled')
        }
    }
    $script:TaskCache
}
# $true / $false, or $null when the task does not exist.
function Get-TaskEnabled([string]$path) {
    $m = Get-TaskMap
    if ($m.ContainsKey($path)) { return $m[$path] }
    $null
}
function Set-TaskEnabled([string]$path, [bool]$enabled) {
    $i = $path.LastIndexOf('\')
    $folder = $path.Substring(0, $i + 1); $name = $path.Substring($i + 1)
    if ($enabled) { Enable-ScheduledTask -TaskPath $folder -TaskName $name -ErrorAction Stop | Out-Null }
    else { Disable-ScheduledTask -TaskPath $folder -TaskName $name -ErrorAction Stop | Out-Null }
    (Get-TaskMap)[$path] = $enabled
}
#endregion

#region Apps de la Store / Store apps
$script:AppxCache = $null
function Get-AppxNames {
    if ($null -eq $script:AppxCache) {
        $r = Invoke-WinPS 'Get-AppxPackage -AllUsers | ForEach-Object { $_.Name }' 180
        if (-not $r.Ok) { throw "Get-AppxPackage: $($r.Err)".Trim() }
        $script:AppxCache = @{}
        foreach ($n in ($r.Out -split "`r?`n")) { if ($n.Trim()) { $script:AppxCache[$n.Trim()] = $true } }
    }
    $script:AppxCache
}
function Remove-AppxByName([string]$name) {
    $n = $name.Replace("'", "''")
    $r = Invoke-WinPS ("Get-AppxPackage -AllUsers -Name '$n' | ForEach-Object { Remove-AppxPackage -Package `$_.PackageFullName -AllUsers -ErrorAction SilentlyContinue };" +
        "Get-AppxPackage -Name '$n' | Remove-AppxPackage -ErrorAction SilentlyContinue;" +
        "Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq '$n' | Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Out-Null;" +
        "if (Get-AppxPackage -AllUsers -Name '$n') { Write-Error 'still installed for at least one user'; exit 1 }") 600
    if (-not $r.Ok) { throw "Remove-AppxPackage ${name}: $($r.Err)".Trim() }
    if ($script:AppxCache) { $script:AppxCache.Remove($name) }
}
#endregion

#region SystemParametersInfo y Papelera / and Recycle Bin
function Initialize-Native {
    if ('Optz.Native' -as [type]) { return }
    Add-Type -Namespace Optz -Name Native -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true)] public static extern bool SystemParametersInfo(uint action, uint uiParam, ref int pvParam, uint winIni);
[DllImport("user32.dll", EntryPoint = "SystemParametersInfo", SetLastError = true)] public static extern bool SystemParametersInfoPtr(uint action, uint uiParam, IntPtr pvParam, uint winIni);
[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SHEmptyRecycleBin(IntPtr hwnd, string root, uint flags);
'@
}
function Get-Spi([uint32]$action) {
    Initialize-Native
    $v = 0
    if ([Optz.Native]::SystemParametersInfo($action, 0, [ref]$v, 0)) { return $v }
    $null
}
function Set-Spi([uint32]$action, [bool]$viaUi, [int]$value) {
    Initialize-Native
    # SPIF_UPDATEINIFILE | SPIF_SENDCHANGE: applies at once and is saved in the user profile.
    $ok = if ($viaUi) { [Optz.Native]::SystemParametersInfoPtr($action, [uint32]$value, [IntPtr]::Zero, 3) }
          else { [Optz.Native]::SystemParametersInfoPtr($action, 0, [IntPtr]$value, 3) }
    if (-not $ok) { throw ('SystemParametersInfo 0x{0:X4} failed' -f $action) }
}
#endregion
