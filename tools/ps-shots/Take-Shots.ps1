# Screenshots of the PowerShell edition in real console windows (CI only, disposable runner).
# Each scenario opens a new window, types like a person would and saves the window as PNG.
param([string]$Out = 'ps-shots')

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$Out = New-Item -ItemType Directory -Force $Out | Select-Object -ExpandProperty FullName
$work = New-Item -ItemType Directory -Force (Join-Path $env:TEMP 'ps-shots-work') | Select-Object -ExpandProperty FullName
$winps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
$script:Problems = @()

# Helper exe (needs its own process to attach to another console).
$tool = Join-Path $work 'ConsoleTool.exe'
$csc = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $csc)) { $csc = "$env:SystemRoot\Microsoft.NET\Framework\v4.0.30319\csc.exe" }
& $csc /nologo /optimize /out:$tool /r:System.Drawing.dll "$PSScriptRoot\ConsoleTool.cs"
if ($LASTEXITCODE) { throw 'ConsoleTool did not compile' }

# Spanish, like the person who asked for them; the script would follow the Windows language anyway.
Set-Culture es-ES
New-Item -ItemType Directory -Force "$env:ProgramData\Optimizzzer" | Out-Null
Set-Content "$env:ProgramData\Optimizzzer\ps-settings.json" '{"riskAccepted":false,"lang":"es"}' -Encoding UTF8

# Local copy of the one-line start: the same site/run file with the real SHA-256 (Pages is not on yet).
$ps1 = Join-Path $root 'ps\optimizzzer.ps1'
$hash = (Get-FileHash $ps1 -Algorithm SHA256).Hash
$run = (Get-Content (Join-Path $root 'site\run\index.html') -Raw).Replace('__URL__', 'http://localhost:8080/optimizzzer.ps1').Replace('__TAG__', 'v1.4.0')
$server = [powershell]::Create()
[void]$server.AddScript({
    param($good, $bad, $ps1)
    $l = New-Object Net.HttpListener; $l.Prefixes.Add('http://localhost:8080/'); $l.Start()
    while ($true) {
        $c = $l.GetContext(); $p = $c.Request.Url.AbsolutePath.TrimEnd('/')
        $body = switch ($p) { '/run' { [Text.Encoding]::UTF8.GetBytes($good) } '/run-otro' { [Text.Encoding]::UTF8.GetBytes($bad) } '/optimizzzer.ps1' { Start-Sleep -Seconds 2; [IO.File]::ReadAllBytes($ps1) } default { $null } }
        if ($body) { $c.Response.ContentType = 'text/plain; charset=utf-8'; $c.Response.OutputStream.Write($body, 0, $body.Length) } else { $c.Response.StatusCode = 404 }
        $c.Response.Close()
    }
}).AddArgument($run.Replace('__SHA256__', $hash)).AddArgument($run.Replace('__SHA256__', ('0' * 64))).AddArgument($ps1)
$null = $server.BeginInvoke()

function Open-Window([string]$exe, [switch]$Prompt) {
    $prep = Join-Path $work 'prep.ps1'
    $start = if ($Prompt) { 'Set-Location $env:USERPROFILE' } else { "& '$ps1'" }
    Set-Content $prep @"
`$r = `$Host.UI.RawUI
`$r.BackgroundColor = 'Black'; `$r.ForegroundColor = 'Gray'
`$w = [Math]::Min(110, `$r.MaxPhysicalWindowSize.Width); `$h = [Math]::Min(38, `$r.MaxPhysicalWindowSize.Height)
`$r.BufferSize = New-Object Management.Automation.Host.Size(`$w, 3000)
`$r.WindowSize = New-Object Management.Automation.Host.Size(`$w, `$h)
`$r.WindowTitle = 'Administrador: ' + `$(if (`$PSVersionTable.PSEdition -eq 'Core') { 'PowerShell 7' } else { 'Windows PowerShell' })
Remove-Module PSReadLine -ErrorAction SilentlyContinue
Clear-Host
$start
"@ -Encoding UTF8
    $p = Start-Process $exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$prep`"" -PassThru
    $deadline = (Get-Date).AddSeconds(40)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 500
        $h = (& $tool hwnd $p.Id | Select-Object -Last 1) -as [long]
        if ($h) { return @{ Proc = $p; Pid = $p.Id; Hwnd = $h } }
    }
    Write-Host "  window list: $((Get-Process | Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object { "$($_.Name)=$($_.MainWindowHandle)" }) -join ', ')"
    throw "No window for $exe"
}
function Close-Window($w) {
    Stop-Process -Id $w.Pid -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500
}
function Send($w, [string]$text, [switch]$NoEnter) {
    & $tool send $w.Pid $(if ($NoEnter) { $text } else { $text + '\n' }) | Out-Null
    Start-Sleep -Milliseconds 900
}
function Wait-For($w, [string]$pattern, [int]$seconds = 60) {
    $o = & $tool wait $w.Pid $pattern $seconds
    if ($LASTEXITCODE) { $script:Problems += "timeout waiting for /$pattern/"; Write-Host "  !! timeout /$pattern/`n$($o -join "`n")"; return $false }
    $true
}
function Shot($w, [string]$name) {
    Start-Sleep -Milliseconds 400
    $file = Join-Path $Out "$name.png"
    & $tool shot $w.Hwnd $file | Out-Null
    if ($LASTEXITCODE) { $script:Problems += "$name is blank" }
    Write-Host "  shot $name"
}
function Step($w, $keys, [string]$pattern, [string]$name, [int]$seconds = 60) {
    if ($null -ne $keys) { Send $w $keys }
    if (Wait-For $w $pattern $seconds) { if ($name) { Shot $w $name } }
}
$menu = 'Elige una opci'
$exitCode = 0
try {

Write-Host '== One-line start'
$w = Open-Window $winps -Prompt
Wait-For $w 'PS .*>' 30 | Out-Null
Send $w 'irm http://localhost:8080/run | iex' -NoEnter
Shot $w '01-una-linea-escrita-copia-local'
Step $w '' 'Descargando' '02-una-linea-descargando-copia-local' 30
Step $w $null $menu '03-menu-principal' 90
Close-Window $w

$w = Open-Window $winps -Prompt
Wait-For $w 'PS .*>' 30 | Out-Null
Step $w 'irm http://localhost:8080/run-otro | iex' 'No se ejecut' '04-una-linea-hash-distinto-no-ejecuta' 30
Close-Window $w

Write-Host '== Levels'
$w = Open-Window $winps
Wait-For $w $menu 90 | Out-Null
Step $w '1' 'Equilibrado < Juegos' '05-niveles' 240
Step $w '3' '\(S/N\)' '06-nivel-juegos-antes-de-aplicar'
Step $w 's' 'Paso \d+ de \d+' '07-nivel-juegos-aplicando' 180
Step $w $null 'Para deshacer|Reiniciarlo ahora' '08-nivel-juegos-listo' 600
if ((& $tool text $w.Pid) -match 'Reiniciarlo ahora') { Step $w 'n' 'Para deshacer' '08b-nivel-juegos-listo' }
Send $w ''
Step $w '0' $menu $null
Write-Host '== History'
Step $w '12' 'Historial y deshacer' '09-historial'
Step $w '1' 'deshace toda la sesi' '10-historial-sesion'
Step $w 'D' '\(S/N\)' $null
Step $w 's' 'Pulsa Enter' '11-historial-sesion-deshecha' 300
Close-Window $w

Write-Host '== Customize'
$w = Open-Window $winps
Wait-For $w $menu 90 | Out-Null
Step $w '2' 'Elige una categor' '12-personalizar' 240
Step $w '1' 'Escribe n' '13-personalizar-categoria'
Step $w '1,3-5' '\[x\]' '14-personalizar-marcados'
Step $w 'v 2' 'Pulsa Enter' '15-personalizar-ficha'
Send $w ''
Step $w '0' 'Aplicar los' '16-personalizar-con-marcados'
Close-Window $w

Write-Host '== Tools'
$tools = @(
    @{ Key = '3'; Wait = 'Medir 10'; Name = '17-mediciones'; Then = @(@{ Keys = '1'; Wait = 'Medici.n guardada'; Name = '18-mediciones-resultado'; Sec = 90 }) },
    @{ Key = '4'; Wait = 'para marcar o desmarcar'; Name = '19-limpieza'; Sec = 300 },
    @{ Key = '5'; Wait = 'Apps de la Store'; Name = '20-programas'; Then = @(
        @{ Keys = '1'; Wait = 'N.mero o comando'; Name = '21-programas-lista'; Sec = 120 },
        @{ Keys = '/microsoft'; Wait = 'Buscando'; Name = '22-programas-busqueda' },
        @{ Keys = '1'; Wait = $menu; Name = '23-programa-detalle' }) },
    @{ Key = '6'; Wait = 'Reparaci'; Name = '24-reparacion'; Then = @(@{ Keys = '1'; Wait = 'Empezar'; Name = '25-reparacion-detalle' }) },
    @{ Key = '7'; Wait = 'N.mero o comando'; Name = '26-programas-de-inicio'; Sec = 60 },
    @{ Key = '8'; Wait = 'N.mero o comando'; Name = '27-servicios'; Sec = 120; Then = @(
        @{ Keys = '/Windows Update'; Wait = 'Buscando'; Name = '28a-servicios-busqueda' },
        @{ Keys = '1'; Wait = 'Tipo de inicio:'; Name = '28-servicio-detalle' }) },
    @{ Key = '9'; Wait = 'N.mero o comando'; Name = '29-tareas'; Sec = 120 },
    @{ Key = '10'; Wait = 'Ahora mismo'; Name = '30-red-dns'; Then = @(@{ Keys = 'M'; Wait = 'Pulsa Enter'; Name = '31-red-dns-velocidad'; Sec = 90 }) },
    @{ Key = '11'; Wait = 'Activar el modo juego|de las que cerrar'; Name = '32-modo-juego' },
    @{ Key = '13'; Wait = 'Lo entiendes'; Name = '33-bajo-tu-responsabilidad-aviso'; Then = @(
        @{ Keys = 's'; Wait = $menu; Name = '34-bajo-tu-responsabilidad' },
        @{ Keys = 'W'; Wait = $menu; Name = '35-pausar-windows-update' }) },
    @{ Key = '14'; Wait = 'Borrar los datos'; Name = '36-datos-y-rastros' },
    @{ Key = '15'; Wait = 'Main menu'; Name = '37-menu-principal-en-ingles' }
)
foreach ($t in $tools) {
    Write-Host "== $($t.Name)"
    $w = Open-Window $winps
    if (Wait-For $w $menu 90) {
        Step $w $t.Key $t.Wait $t.Name $(if ($t.Sec) { $t.Sec } else { 60 })
        foreach ($s in @($t.Then | Where-Object { $_ })) { Step $w $s.Keys $s.Wait $s.Name $(if ($s.Sec) { $s.Sec } else { 60 }) }
    }
    Close-Window $w
    # Back to Spanish after the language screenshot.
    Set-Content "$env:ProgramData\Optimizzzer\ps-settings.json" '{"riskAccepted":false,"lang":"es"}' -Encoding UTF8
}

if ($pwsh) {
    Write-Host '== PowerShell 7'
    $w = Open-Window $pwsh
    Step $w $null $menu '38-menu-principal-powershell-7' 90
    Close-Window $w
}

$n = @(Get-ChildItem $Out -Filter *.png).Count
Write-Host "$n screenshots in $Out"
if ($script:Problems.Count) { Write-Host ("Problems:`n  " + ($script:Problems -join "`n  ")) }
if ($n -lt 30) { throw "Only $n screenshots" }
} catch {
    Write-Host "FAILED: $($_.Exception.Message)`n$($_.ScriptStackTrace)"
    $exitCode = 1
}
# The local web server runs on a background thread: end the process explicitly.
[Environment]::Exit($exitCode)
