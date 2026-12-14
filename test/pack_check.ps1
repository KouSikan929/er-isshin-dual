. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'
$h=Split-Path $PSScriptRoot
foreach($n in 'c0000.anibnd.dcx','c0000_a6x.anibnd.dcx','c0000.behbnd.dcx'){ $a=Read-Binder "$h\base\chr\$n"; $b=Read-Binder "$h\build\chr\$n"; $A2=@{}; foreach($f in $a.Files){ $A2[$f.ID]=$f }; $same=0
  foreach($f in $b.Files){ $o=$A2[$f.ID]; if(!$o){ "$n NEW $($f.ID) $($f.Bytes.Length) $($f.Name)" } elseif($o.Name -ne $f.Name -or ![Linq.Enumerable]::SequenceEqual([byte[]]$o.Bytes,[byte[]]$f.Bytes)){ "$n CHANGED $($f.ID) $($f.Name)" } else { $same++ } }; "$n same $same of $($a.Files.Count); header equal: $($a.Version -eq $b.Version -and $a.Format -eq $b.Format -and $a.Unk04 -eq $b.Unk04 -and $a.Extended -eq $b.Extended)" }
$t=Read-Tae (Read-Binder "$h\build\chr\c0000.anibnd.dcx") 723
foreach($a in $t.Animations){ "$($a.ID) import $($a.MiniHeader.ImportHKXSourceAnimID) events $($a.Events.Count) groups $($a.EventGroups.Count)"; foreach($e in $a.Events|? Type -in 1,129,96,66,792){ $y=$e.GetParameterBytes($false); " t$($e.Type) $([math]::Round($e.StartTime,2))-$([math]::Round($e.EndTime,2)) $((0..3|% { [BitConverter]::ToInt32($y,4*$_) }) -join ' ')" } }
