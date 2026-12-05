
#region DATA (generated)
#endregion

$script:D = $script:DataJson | ConvertFrom-Json
Remove-Variable -Name DataJson -Scope Script
$script:TweakById = @{}
foreach ($t in $script:D.tweaks) { $script:TweakById[$t.id] = $t }
