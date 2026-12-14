# the clips of the 5143 version must be exactly those of a backup of it.  same_as_before.ps1 <backup folder>
param([Parameter(Mandatory)][string]$Old)
. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'
$h=Split-Path $PSScriptRoot; $t=@(); foreach($p in "$Old\chr","$h\build\chr"){ $t+=,(Read-Tae (Read-Binder "$p\c0000.anibnd.dcx") 723) }
function Get-Text($a){ "$($a.MiniHeader.ImportHKXSourceAnimID)`n" + (($a.Events|% { "$($_.Type) $($_.StartTime) $($_.EndTime) $([BitConverter]::ToString($_.GetParameterBytes($false)))" }|sort) -join "`n") }
$n=0; foreach($a in $t[0].Animations){ $b=$t[1].Animations|? ID -EQ $a.ID; if(!$b){ "missing $($a.ID)"; continue }; $x=Get-Text $a; $y=Get-Text $b; if($x -eq $y){ $n++ } else { "differs $($a.ID): " + ((Compare-Object ($x -split "`n") ($y -split "`n")|% { "$($_.SideIndicator) $($_.InputObject)" }) -join ' ; ') } }
"same $n of $($t[0].Animations.Count); new: $(($t[1].Animations.ID|? { $_ -notin $t[0].Animations.ID }) -join ' ')"
$hk=@(); foreach($p in "$Old\chr","$h\build\chr"){ $d=@{}; (Read-Binder "$p\c0000_a6x.anibnd.dcx").Files|% { $d[$_.ID]=$_.Bytes }; $hk+=$d }; $bad=@($hk[0].Keys|? { !$hk[1][$_] -or ![Linq.Enumerable]::SequenceEqual([byte[]]$hk[0][$_],[byte[]]$hk[1][$_]) }); "skeleton files same $($hk[0].Count-$bad.Count) of $($hk[0].Count) $bad"
