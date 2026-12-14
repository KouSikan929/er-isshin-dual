# every weapon that triggers the moves must have an attack row for each judge number the clips use, and the guard numbers must be known to the game
. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'
$h=Split-Path $PSScriptRoot; $r=Open-Regulation "$h\build\regulation.bin"
$atk=@{}; (Open-Param $r 'AtkParam_Pc').Rows|% { $atk[$_.ID]=1 }; $blt=@{}; $raw=($r.Files|? Name -like '*\Bullet.param').Bytes; for($i=0;$i -lt [BitConverter]::ToUInt16($raw,10);$i++){ $blt[[BitConverter]::ToInt32($raw,64+24*$i)]=1 }
$beh=@{}; (Open-Param $r 'BehaviorParam_PC').Rows|% { $beh[$_.ID]=@([int]$_['refType'].Value,[int]$_['refId'].Value) }; $spe=@{}; (Open-Param $r 'SpEffectParam').Rows|% { $spe[$_.ID]=1 }
$t=Read-Tae (Read-Binder "$h\build\chr\c0000.anibnd.dcx") 723; $need=@{R=@{};L=@{}}; $free=@{}; $g=@{}; $miss=@()
foreach($a in $t.Animations){ foreach($e in $a.Events){ $y=$e.GetParameterBytes($false); if($y.Length -lt 12){ continue }; $j=[BitConverter]::ToInt32($y,8)
  if($e.Type -eq 1){ if($j -ge 3000){ $free[$j]=0 } else { $need[$(if([BitConverter]::ToInt32($y,4) -eq 1){'L'}else{'R'})][$j]=1 } } elseif($e.Type -eq 2){ $free[$j]=1 }
  elseif($e.Type -eq 0 -and [BitConverter]::ToInt32($y,0) -eq 3){ $g[$j]+=@($a.ID) } elseif($e.Type -in 66,67){ $q=[BitConverter]::ToInt32($y,0); if(!$spe[$q]){ $miss+="$($a.ID):$q" } } } }
"free judges:"; foreach($j in $free.Keys|sort){ $b=$beh[[int]([math]::Floor($j/1000)*100000000+$j%1000)];   # judges of the 3000 block (skills of the game) and the 7000 block (ours) have one row each, whatever the weapon
     "  $j refType $($b[0]) -> $($b[1]) kind ok $($b[0] -eq $free[$j]) row $(if($b[0]){ [bool]$blt[$b[1]] }else{ [bool]$atk[$b[1]] })" }
"speffects missing: $($miss -join ' ')"; "guard judges: $(($g.Keys|sort|% { "$_ (clips $($g[$_] -join ',')) rows $([bool]$beh[100000000+$_]) $([bool]$beh[800000000+$_%1000])" }) -join ' ; ')"
$w=(Open-Param $r 'EquipParamWeapon').Rows; $cat=@{R=@{3='直剑';9='曲剑';13='刀';15='刺剑';16='重刺剑';1='短剑'};L=@{25='矛';28='大矛';29='戟';31='镰刀'}}
foreach($s in 'R','L'){ "hand $s judges $(($need[$s].Keys|sort) -join ',')"; $types=@{}; $bad=@{}; $n=0; foreach($x in $w){ $k=[int]$x['wepType'].Value; if($k -notin $(if($s -eq 'R'){1,3,9,13,15,16}else{25,28,29,31}) -or $x.ID -lt 1000000){ continue }; $n++; $types[$k]+=1; $v=[int]$x['behaviorVariationId'].Value
  foreach($j in $need[$s].Keys){ $b=$beh[100000000+$v*1000+$j]; $fb=$beh[100000000+([math]::Floor($v/100)*100)*1000+$j]; if(!$b -and !$fb -and !$beh[100000000+$j]){ $bad["$k var $v judge $j"]+=1 } elseif($b -and !$b[0] -and !$atk[$b[1]]){ $bad["atk $v $j"]+=1 } } }
  "  weapons $n types $(($types.Keys|sort|% { "$_=$($types[$_])" }) -join ' ') ; without row: $(($bad.Keys|sort) -join ' | ')" }
# FP of the L2 skill: rows that take 1, 2, 4, 8, 16, 32 FP once ; and the number the script starts from
$cfg=Get-Content "$h\moves.json" -Raw -Encoding utf8|ConvertFrom-Json; $fp=@(); $like=$null; foreach($x in (Open-Param $r 'SpEffectParam').Rows){ if($x.ID -ge $cfg.fp.first -and $x.ID -lt $cfg.fp.first+$cfg.fp.rows){ $fp+=$x }; if($x.ID -eq $cfg.fp.like){ $like=$x } }
$lua=Get-Content "$h\build\action\script\c0000.hks" -Raw; $row=[int]([regex]::Match($lua,'ISSHINDUAL_FP_ROW = (\d+)').Groups[1].Value); $c=$like.Cells; $names=@($c|% { $_.Def.InternalName })
$ok=$fp.Count -eq 6 -and $row -eq $cfg.fp.first; $txt=foreach($x in $fp){ $d=$x.Cells; $o=@(); for($i=0;$i -lt $names.Count;$i++){ if("$($d[$i].Value)" -ne "$($c[$i].Value)"){ $o+="$($names[$i])=$($d[$i].Value)" } }
  if($x['changeMagicPoint'].Value -ne [math]::Pow(2,$x.ID-$cfg.fp.first) -or $o.Count -ne 3){ $ok=$false }; "  $($x.ID) differs from the game's row $($cfg.fp.like) (changeMagicPoint=$($like['changeMagicPoint'].Value) effectEndurance=$($like['effectEndurance'].Value) motionInterval=$($like['motionInterval'].Value)) in: $($o -join ' ')" }
"FP rows ok $ok ; script starts at $row"; $txt
# the L2 skill: its hit row heals the attacker, the cast row lowers damage taken ; lightning on both weapons in the jump R2
$sk=$cfg.skill; $sp=@{}; foreach($x in (Open-Param $r 'SpEffectParam').Rows){ if($x.ID -in $sk.guard,$sk.heal,3166,3168,1830,45){ $sp[$x.ID]=$x } }; $ar=$null; $like=$null; foreach($x in (Open-Param $r 'AtkParam_Pc').Rows){ if($x.ID -eq $sk.atk){ $ar=$x }; if($x.ID -eq $sk.hit_like){ $like=$x } }
$d=@(); for($i=0;$i -lt $ar.Cells.Count;$i++){ if("$($ar.Cells[$i].Value)" -ne "$($like.Cells[$i].Value)"){ $d+="$($ar.Cells[$i].Def.InternalName)=$($ar.Cells[$i].Value)" } }
"skill hit $($sk.atk) differs from the game's $($sk.hit_like) in: $($d -join ' ') ; ok $($d.Count -eq 1 -and $d[0] -eq "spEffectId1=$($sk.heal)") ; behavior row -> $($beh[[int](700000000+$sk.judge-7000)] -join ' ')"
function Get-RowDiff($x,$y){ $o=@(); for($i=0;$i -lt $x.Cells.Count;$i++){ if("$($x.Cells[$i].Value)" -ne "$($y.Cells[$i].Value)"){ $o+="$($x.Cells[$i].Def.InternalName)=$($x.Cells[$i].Value)" } }; $o -join ' ' }
"heal row $($sk.heal) differs from Blood Tax 1830 in: $(Get-RowDiff $sp[[int]$sk.heal] $sp[1830])"; "cast row $($sk.guard) differs from the game's 45 in: $(Get-RowDiff $sp[[int]$sk.guard] $sp[45])"
foreach($a in $t.Animations|? ID -in 40200,40310,32500,32505){ $o=foreach($e in $a.Events|sort StartTime){ $y=$e.GetParameterBytes($false); if($e.Type -in 66,67 -and [BitConverter]::ToInt32($y,0) -in 3166,3168,$sk.guard){ "{0}:{1} {2:n2}-{3:n2}" -f $e.Type,[BitConverter]::ToInt32($y,0),$e.StartTime,$e.EndTime } elseif($e.Type -in 1,2){ "{0}:judge {1} {2:n2}-{3:n2}" -f $e.Type,[BitConverter]::ToInt32($y,8),$e.StartTime,$e.EndTime } }; "$($a.ID): $($o -join ' | ')" }
"lightning rows in the game: 3166 right $([bool]$sp[3166]) power $($sp[3166]['thunderAttackPower'].Value) for $($sp[3166]['effectEndurance'].Value) s ; 3168 left $([bool]$sp[3168]) power $($sp[3168]['thunderAttackPower'].Value) for $($sp[3168]['effectEndurance'].Value) s"
