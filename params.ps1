# Adds the parameter rows the moves need (move markers, deflect, sword waves, pistol, lightning) to the installed game's regulation.bin.
#   params.ps1 <unpacked mod 5016 folder> <unpacked mod 5143 folder>     -> build\regulation.bin      Only new rows are added, no existing row changes.
param([Parameter(Mandatory)][string]$Mod,[Parameter(Mandatory)][string]$Mod2)
. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'
$here=$PSScriptRoot; $cfg=Get-Content "$here\moves.json" -Raw -Encoding utf8|ConvertFrom-Json; $w="$here\work\params"; foreach($d in 'mod','mod2','game','new'){ New-Item -ItemType Directory -Force "$w\$d"|Out-Null }
$P='BehaviorParam_PC','Bullet','AtkParam_Pc','SpEffectParam','SpEffectVfxParam'
$mr=Open-Regulation "$Mod\regulation.bin"; $gr=Open-Regulation; $m2=Open-Regulation "$Mod2\regulation.bin"
foreach($f in $m2.Files){ $n=[IO.Path]::GetFileNameWithoutExtension($f.Name); if($n -in 'BehaviorParam_PC','Bullet','AtkParam_Pc'){ [IO.File]::WriteAllBytes("$w\mod2\$n.param",$f.Bytes) } }   # 5143: its pistol shot and dragon flash waves, unchanged
foreach($f in $gr.Files){ $n=[IO.Path]::GetFileNameWithoutExtension($f.Name); if($n -in $P){ [IO.File]::WriteAllBytes("$w\game\$n.param",$f.Bytes) } }
foreach($f in $mr.Files){ $n=[IO.Path]::GetFileNameWithoutExtension($f.Name); if($n -in 'BehaviorParam_PC','Bullet','SpEffectVfxParam'){ [IO.File]::WriteAllBytes("$w\mod\$n.param",$f.Bytes) } }
# the source mod scales these with the magic / thunder its own weapon has; ordinary weapons have none, so they use physical attack power here
$a=Open-Param $mr 'AtkParam_Pc'; $row=@{}; foreach($x in $a.Rows){ $row[$x.ID]=$x }
function Set-Row($id,$h){ foreach($k in $h.Keys){ $row[$id][$k].Value=$h[$k] } }
Set-Row 900950130 @{atkMagCorrection=0;atkPhysCorrection=240}       # dragon flash wave
Set-Row 900950133 @{atkMagCorrection=0;atkPhysCorrection=160}       # flying blades
Set-Row 900950030 @{atkPhysCorrection=120}; Set-Row 900950031 @{atkPhysCorrection=40}    # pistol
Set-Row 900950150 @{atkThunCorrection=0;atkThun=140;hit0_DmyPoly1=20100;hit0_DmyPoly2=20120;spEffectId1=-1}   # lightning on the left weapon, beside its normal hit
[IO.File]::WriteAllBytes("$w\mod\AtkParam_Pc.param",$a.Write())
$s=Open-Param $mr 'SpEffectParam'; $d=$s.Rows|? ID -EQ 9000050      # the window right after pressing guard: the source weapon blocks 80%, ordinary ones about 40%
foreach($e in 'Physics','Magic','Fire','Thunder','Dark'){ foreach($t in 'Player','Enemy'){ $d["def${t}DmgCorrectRate_$e"].Value=0.3 } }
# FP cost of the L2 skill: rows that take 1, 2, 4, 8, 16 and 32 FP once, the script adds the ones that sum up to the cost. Copies of the game's own FP row 120510
$fp=$cfg.fp; $g=Open-Param $gr 'SpEffectParam'; $tm=$null; foreach($x in $g.Rows){ if($x.ID -eq $fp.like){ $tm=$x; break } }; if(!$tm){ throw 'no FP row' }; $tc=$tm.Cells; $ix=@{}; for($i=0;$i -lt $tc.Count;$i++){ $ix[$tc[$i].Def.InternalName]=$i }
if($tc[$ix['changeMagicPoint']].Value -le 0 -or $tc[$ix['effectTargetSelf']].Value -ne 1){ throw 'FP row is not what it was' }
for($k=0;$k -lt $fp.rows;$k++){ $id=$fp.first+$k; foreach($x in $g.Rows){ if($x.ID -eq $id){ throw "row $id is taken" } }; $n=[SoulsFormats.PARAM+Row]::new($id,'',$s.AppliedParamdef); $nc=$n.Cells; for($i=0;$i -lt $tc.Count;$i++){ $nc[$i].Value=$tc[$i].Value }
  $nc[$ix['changeMagicPoint']].Value=[int][math]::Pow(2,$k); $nc[$ix['effectEndurance']].Value=[single]0.1; $nc[$ix['motionInterval']].Value=[single]1; $s.Rows.Add($n) }   # one tick when added, like the game's bleed row 6410 (lasts 1 s, interval 2 s)
# the L2 skill. While it is cast: 90 % less damage taken, a copy of row 45 (the window the game puts on every attack; lasts 0.1 s and the animation keeps it alive), with the fields Endure (1650) lowers damage with.
# When its hit lands: 30 % of max HP back, a copy of Blood Tax's row 1830, which the attack row hands to the attacker.
$sk=$cfg.skill
function Copy-Row([int]$like,[int]$id,$set,$was){ $t=$null; foreach($x in $g.Rows){ if($x.ID -eq $like){ $t=$x }; if($x.ID -eq $id){ throw "row $id is taken" } }; if(!$t){ throw "no row $like" }
  foreach($k in $was.Keys){ if([math]::Abs([double]$t.Cells[$ix[$k]].Value-[double]$was[$k]) -gt 1e-4){ throw "row $like is not what it was: $k" } }
  $n=[SoulsFormats.PARAM+Row]::new($id,'',$s.AppliedParamdef); for($i=0;$i -lt $tc.Count;$i++){ $n.Cells[$i].Value=$t.Cells[$i].Value }
  foreach($k in $set.Keys){ $c=$n.Cells[$ix[$k]]; $c.Value=[Convert]::ChangeType($set[$k],$c.Value.GetType()) }; $s.Rows.Add($n) }
$cut=@{ thrustDamageCutRate=1; stateInfo=0 }; foreach($e in 'Physics','Magic','Fire','Thunder','Dark'){ foreach($t in 'Player','Enemy'){ $cut["def${t}DmgCorrectRate_$e"]=$sk.taken } }
Copy-Row 45 $sk.guard $cut @{ effectEndurance=0.1; thrustDamageCutRate=1.15; defEnemyDmgCorrectRate_Physics=1 }
# its look and timing are the Assassin's Crimson Dagger's heal (row 350502: red glow 350500, one heal, 1 s)
Copy-Row 1830 $sk.heal @{ changeHpRate=-$sk.heal_percent; changeHpPoint=0; vfxId=350500; effectEndurance=1; motionInterval=4 } @{ changeHpRate=-2; changeHpPoint=-25; effectTargetAttacker=1; vfxId=8680 }
[IO.File]::WriteAllBytes("$w\mod\SpEffectParam.param",$s.Write())
& 'D:\game_demo\er-analysis-tools\run-python.cmd' "$here\params.py"; if($LASTEXITCODE){ throw 'params.py failed' }
foreach($f in $gr.Files){ $n=[IO.Path]::GetFileNameWithoutExtension($f.Name); if($n -in $P){ $f.Bytes=[IO.File]::ReadAllBytes("$w\new\$n.param") } }
[SoulsFormats.Cryptography.RegulationDecryptor]::EncryptERRegulation("$here\build\regulation.bin",$gr)
# read back: same version, same files, and every old row byte for byte
$nr=Open-Regulation "$here\build\regulation.bin"; $or=Open-Regulation; if($nr.Version -ne $or.Version -or $nr.Files.Count -ne $or.Files.Count){ throw 'regulation header differs' }
for($i=0;$i -lt $or.Files.Count;$i++){ $n=[IO.Path]::GetFileNameWithoutExtension($or.Files[$i].Name); if($or.Files[$i].Name -ne $nr.Files[$i].Name){ throw "order $n" }
  if($n -in $P){ continue }   # checked row by row in params.py
  if(-not [Linq.Enumerable]::SequenceEqual([byte[]]$or.Files[$i].Bytes,[byte[]]$nr.Files[$i].Bytes)){ throw "changed: $n" } }
"regulation $($nr.Version) written, $($nr.Files.Count) params, $($P.Count) extended"
