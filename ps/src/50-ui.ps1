
#region Consola / Console UI
# Every color comes with a word or a marker ([OK], [!], [X]), so nothing depends on seeing color.
$script:Spin = @('|', '/', '-', '\')
$script:Interactive = -not $SelfTest

# Long text wraps between words at the window width, keeping its indent, instead of breaking words.
function Split-Wrap([string]$text, [int]$start = 0) {
    $width = 100
    # No real window (redirected output) reports 0 or a tiny width: keep 100 then.
    try { $w = $Host.UI.RawUI.WindowSize.Width; if ($w -ge 40) { $width = $w - 1 } } catch { }
    if ($text.Length + $start -le $width) { return , @($text) }
    $indentLen = $start + ($text.Length - $text.TrimStart().Length)
    if ($indentLen -gt [int]($width * 0.6)) { $indentLen = 9 }
    $indent = ' ' * $indentLen
    $lines = New-Object System.Collections.Generic.List[string]
    $cur = $text.Substring(0, $text.Length - $text.TrimStart().Length); $first = $true
    foreach ($word in ($text.Trim() -split ' ')) {
        $limit = if ($first) { $width - $start } else { $width }
        if ($cur.Trim().Length -and ($cur.Length + 1 + $word.Length) -gt $limit) { $lines.Add($cur); $cur = $indent + $word; $first = $false }
        elseif ($cur.Trim().Length) { $cur += ' ' + $word } else { $cur += $word }
    }
    $lines.Add($cur)
    , $lines.ToArray()
}
function Write-Wrapped([string]$text, [string]$color, [int]$start = 0) {
    foreach ($l in (Split-Wrap $text $start)) { if ($color) { Write-Host $l -ForegroundColor $color } else { Write-Host $l } }
}
function Write-Line([string]$text = '', [string]$color = '') { Write-Wrapped $text $color }
function Write-Ok([string]$t) { Write-Host '  [OK] ' -ForegroundColor Green -NoNewline; Write-Wrapped $t '' 7 }
function Write-Warn([string]$t) { Write-Host '  [!]  ' -ForegroundColor Yellow -NoNewline; Write-Wrapped $t '' 7 }
function Write-Fail([string]$t) { Write-Host '  [X]  ' -ForegroundColor Red -NoNewline; Write-Wrapped $t '' 7 }
function Write-Dim([string]$t) { Write-Wrapped $t 'DarkGray' }

function Get-RiskLabel([string]$r) {
    switch ($r) { 'Safe' { L 'Seguro' 'Safe' } 'Moderate' { L 'Moderado' 'Moderate' } default { L 'Avanzado' 'Advanced' } }
}
function Get-RiskColor([string]$r) { switch ($r) { 'Safe' { 'Green' } 'Moderate' { 'Yellow' } default { 'Red' } } }

function Format-Size([double]$bytes) {
    if ($bytes -ge 1GB) { return ('{0:N1} GB' -f ($bytes / 1GB)) }
    if ($bytes -ge 1MB) { return ('{0:N0} MB' -f ($bytes / 1MB)) }
    if ($bytes -ge 1KB) { return ('{0:N0} KB' -f ($bytes / 1KB)) }
    '{0:N0} B' -f $bytes
}

function Show-Header([string]$title) {
    if ($script:Interactive) { Clear-Host }
    Write-Host ''
    Write-Host '  Optimizzzer ' -ForegroundColor Cyan -NoNewline
    Write-Host "$script:Version  PowerShell" -ForegroundColor DarkGray
    $pc = $script:Pc
    $gpu = if ($pc.Gpus.Count) { $pc.Gpus[0] } else { '' }
    Write-Dim ("  {0} {1} ({2})  |  {3}  |  {4} GB RAM  |  {5}" -f $pc.ProductName, $pc.DisplayVersion, $pc.Build, $pc.Cpu, $pc.RamGb, $gpu)
    Write-Dim ('  ' + ('-' * 72))
    if ($title) { Write-Host ''; Write-Host "  $title" -ForegroundColor White; Write-Host '' }
}

function Read-Input([string]$prompt) {
    Write-Host ''
    Write-Host "  $prompt " -ForegroundColor Cyan -NoNewline
    $v = Read-Host
    if ($null -eq $v) { return '' }
    $v.Trim()
}

function Wait-Key {
    if (-not $script:Interactive) { return }
    Write-Host ''
    Write-Dim (L '  Pulsa Enter para volver.' '  Press Enter to go back.')
    [void](Read-Host)
}

# S/N in Spanish, Y/N in English; both answers work in both languages.
function Confirm-Action([string]$question) {
    if (-not $script:Interactive) { return $true }
    while ($true) {
        $a = Read-Input ($question + (L ' (S/N)' ' (Y/N)'))
        if ($a -match '^(s|si|sí|y|yes)$') { return $true }
        if ($a -match '^(n|no|0)$') { return $false }
    }
}

# Menu items: @{ Key = '1'; Text = '...'; Hint = '...' }. Returns the chosen key; '0' is always "back".
function Show-Menu([string]$title, $items, [string]$backText = '', [scriptblock]$intro = $null) {
    $redraw = [bool]$title
    while ($true) {
        if ($redraw) { Show-Header $title } else { Write-Host '' }
        $redraw = [bool]$title
        if ($intro) { & $intro }
        foreach ($i in $items) {
            Write-Host ('  {0,3}  ' -f $i.Key) -ForegroundColor Cyan -NoNewline
            Write-Host $i.Text -NoNewline
            if ($i.Hint) { Write-Wrapped ('   ' + $i.Hint) 'DarkGray' (7 + $i.Text.Length) } else { Write-Host '' }
        }
        Write-Host ''
        Write-Host '    0  ' -ForegroundColor Cyan -NoNewline
        Write-Host $(if ($backText) { $backText } else { L 'Volver' 'Back' })
        $c = Read-Input (L 'Elige una opción:' 'Choose an option:')
        if ($c -eq '0') { return '0' }
        if ($c -match '^[sSqQ]$' -and $backText) { return '0' }
        $hit = @($items | Where-Object { $_.Key -eq $c.ToUpperInvariant() -or $_.Key -eq $c })
        if ($hit.Count) { return $hit[0].Key }
    }
}

# "1,3,5-8" -> 1 3 5 6 7 8 (only numbers between 1 and max).
function Read-Numbers([string]$text, [int]$max) {
    $out = New-Object System.Collections.Generic.List[int]
    foreach ($part in ($text -split '[,\s]+')) {
        if ($part -match '^(\d+)-(\d+)$') { for ($n = [int]$Matches[1]; $n -le [int]$Matches[2]; $n++) { if ($n -ge 1 -and $n -le $max -and -not $out.Contains($n)) { $out.Add($n) } } }
        elseif ($part -match '^\d+$') { $n = [int]$part; if ($n -ge 1 -and $n -le $max -and -not $out.Contains($n)) { $out.Add($n) } }
    }
    , $out.ToArray()
}

# Runs a self-contained script block in another runspace so the spinner keeps moving while it works.
function Invoke-Spin([string]$text, [scriptblock]$work, [object[]]$arguments = @()) {
    $ps = [powershell]::Create()
    [void]$ps.AddScript($work.ToString())
    foreach ($a in $arguments) { [void]$ps.AddArgument($a) }
    $handle = $ps.BeginInvoke()
    $sw = [Diagnostics.Stopwatch]::StartNew(); $i = 0
    while (-not $handle.IsCompleted) {
        if ($script:Interactive) { Write-Host ("`r  {0} {1} ({2} s)   " -f $script:Spin[$i % 4], $text, [int]$sw.Elapsed.TotalSeconds) -NoNewline -ForegroundColor Cyan }
        Start-Sleep -Milliseconds 120; $i++
    }
    try { $out = $ps.EndInvoke($handle) } catch { $err = $_.Exception.InnerException; if (-not $err) { $err = $_.Exception }; $ps.Dispose(); Clear-SpinLine; throw $err }
    $errors = @($ps.Streams.Error)
    $ps.Dispose()
    Clear-SpinLine
    $result = @($out)
    if ($errors.Count -gt 0 -and $result.Count -eq 0) { throw $errors[0].Exception }
    if ($result.Count -eq 1) { return $result[0] }
    $result
}
function Clear-SpinLine { if ($script:Interactive) { Write-Host ("`r" + (' ' * 100) + "`r") -NoNewline } }

# Progress for work done step by step in this runspace: "| Paso 3 de 18: <name>".
function Write-Step([int]$n, [int]$total, [string]$what) {
    if (-not $script:Interactive) { return }
    $line = ("  {0} {1} {2} {3} {4}: {5}" -f $script:Spin[$n % 4], (L 'Paso' 'Step'), $n, (L 'de' 'of'), $total, $what)
    if ($line.Length -gt 98) { $line = $line.Substring(0, 97) + '.' }
    Write-Host ("`r" + $line.PadRight(100)) -NoNewline -ForegroundColor Cyan
}

# A long list with pages and text search. $render turns an item into one line. Returns the chosen item, or $null.
function Select-FromList([string]$title, $items, [scriptblock]$render, [scriptblock]$intro = $null, [string]$extraHelp = '') {
    $all = @($items); $view = $all; $page = 0; $size = 15; $filter = ''
    while ($true) {
        $pages = [math]::Max(1, [math]::Ceiling($view.Count / $size))
        if ($page -ge $pages) { $page = $pages - 1 }
        Show-Header $title
        if ($intro) { & $intro }
        if ($filter) { Write-Dim ("  " + (L 'Buscando' 'Searching') + ": `"$filter`"  ($($view.Count))") }
        if ($view.Count -eq 0) { Write-Warn (L 'No hay nada que mostrar.' 'Nothing to show.') }
        for ($i = $page * $size; $i -lt [math]::Min($view.Count, ($page + 1) * $size); $i++) {
            Write-Host ('  {0,3}  ' -f ($i + 1)) -ForegroundColor Cyan -NoNewline
            & $render $view[$i]
        }
        Write-Host ''
        Write-Dim ("  " + (L "Página $($page + 1) de $pages   |   n siguiente, p anterior, /texto buscar, 0 volver" "Page $($page + 1) of $pages   |   n next, p previous, /text search, 0 back") + $extraHelp)
        $c = Read-Input (L 'Número o comando:' 'Number or command:')
        if ($c -eq '0' -or $c -eq '') { if ($c -eq '0') { return $null } else { continue } }
        if ($c -eq 'n') { if ($page -lt $pages - 1) { $page++ }; continue }
        if ($c -eq 'p') { if ($page -gt 0) { $page-- }; continue }
        if ($c.StartsWith('/')) {
            $filter = $c.Substring(1).Trim(); $page = 0
            $view = @(if ($filter) { @($all | Where-Object { ((& $render $_ 6>&1) -join ' ') -like "*$filter*" -or "$($_.Name)" -like "*$filter*" }) } else { $all })
            continue
        }
        if ($c -match '^\d+$' -and [int]$c -ge 1 -and [int]$c -le $view.Count) { return $view[[int]$c - 1] }
        if ($extraHelp) { return $c }
    }
}

function Show-SearchLink([string]$name) {
    $q = [uri]::EscapeDataString(('"' + $name + '" ' + (L 'qué es' 'what is')))
    $url = "https://www.bing.com/search?q=$q"
    Write-Host ''
    Write-Line (L '  Enlace de búsqueda (cópialo en tu navegador cuando quieras):' '  Search link (copy it into your browser whenever you like):')
    Write-Host "  $url" -ForegroundColor Cyan
    if (Confirm-Action (L '¿Abrirlo ahora en el navegador?' 'Open it now in the browser?')) {
        # Through Explorer, so the browser opens as your normal user and not as administrator.
        Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList "`"$url`""
    }
}
#endregion
