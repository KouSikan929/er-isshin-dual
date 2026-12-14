# Adds the Isshin clips to the game's own player animation packs: hkx -> c0000_a6x.anibnd, new a723.tae -> c0000.anibnd. Moves: moves.json
#   anim.ps1 <unpacked mod 5143 folder: stance and guard poses> <unpacked mod 5016 folder: the moves>
param([Parameter(Mandatory)][string]$Mod,[Parameter(Mandatory)][string]$Moves)
. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'
$here=$PSScriptRoot; $cfg=Get-Content "$here\moves.json" -Raw -Encoding utf8|ConvertFrom-Json
$SOURCE=@{ R=0x1FF; L=0x2FF }                        # last int of event 1, as in the game's own paired attacks (a020_034000)
$mb=Read-Binder "$Mod\chr\c0000.anibnd.dcx"; $mtae=Read-Tae $mb 723; $mst=Read-Tae $mb 72
$mhkx=@{}; foreach($n in 'c0000_a6x','c0000_a1x'){ foreach($f in (Read-Binder "$Mod\chr\$n.anibnd.dcx").Files){ if($f.ID -ge 1000000000){ $mhkx[[int]($f.ID-1000000000)]=$f } } }
$ani=Read-Binder "$here\base\chr\c0000.anibnd.dcx"; $a6=Read-Binder "$here\base\chr\c0000_a6x.anibnd.dcx"
if($ani.Files|? ID -EQ 5000723){ throw 'the game already has a723' }
# everything the game itself uses: event types with their sizes, and ids of effects (96,118..), sounds (128,129), SpEffects (66,67)
$IDPOS=@{ 66=0; 67=0; 96=0; 112=-1; 118=0; 128=4; 129=4; 795=-1 }
function Get-Key($e){ $y=$e.GetParameterBytes($false); $p=$IDPOS[[int]$e.Type]; if($null -eq $p -or $p -lt 0 -or $y.Length -lt $p+4){ return "$($e.Type)/$($y.Length)" }; "$($e.Type)/$($y.Length):$([BitConverter]::ToInt32($y,$p))" }
Import-HKLib; $tmp="$here\work\scaled"; New-Item -ItemType Directory -Force $tmp|Out-Null; $done=@{}
$known=@{}; foreach($f in $ani.Files|? Name -match '\.tae$'){ foreach($a in ([SoulsFormats.TAE]::Read($f.Bytes)).Animations){ foreach($e in $a.Events){ $known[(Get-Key $e)]=1 } } }
$tf=$ani.Files|? ID -EQ 5000757; $tae=[SoulsFormats.TAE]::Read($tf.Bytes); $tae.ID=2723; $tae.Animations.Clear()
# a left-hand swing sound of the game (a036_034000: "1 103660200 102 .. 2") to copy for spear hits
$lsnd=(Read-Tae $ani 36).Animations|? ID -EQ 34000|% Events|? { $_.Type -eq 129 -and [BitConverter]::ToInt32($_.GetParameterBytes($false),4) -eq 103660200 }|select -First 1
function Get-Ints{ $y=[byte[]]::new(4*$args.Count); for($i=0;$i -lt $args.Count;$i++){ [BitConverter]::GetBytes([int]$args[$i]).CopyTo($y,4*$i) }; ,$y }
function Add-Event($a,[float]$s,[float]$e,[int]$type,[byte[]]$bytes){ $n=[SoulsFormats.TAE+Event]::new($s,$e,$type,0,$bytes,$false); $g=$a.EventGroups|? GroupType -EQ $type|select -First 1
  if(!$g){ $g=[SoulsFormats.TAE+EventGroup]::new($type); $a.EventGroups.Add($g) }; $n.Group=$g; $a.Events.Add($n) }
# ---- the left weapon does not slide through the hand: where a clip moves its bone along the hand (Isshin lets the spear glide, up to 1.3 m), the bone keeps the place it has at rest and only turns.
# Spline data of one block: 4 mask bytes per track, then per track position, rotation, scale. A moving position channel is "lowest value, highest value, control points between them": lowest = highest = the rest value makes it constant.
$LOCK=$cfg.lock; $QA=@{0=4;1=1;2=2;5=4}; $QS=@{0=4;1=5;2=6;5=16}; New-Item -ItemType Directory -Force "$here\work\prelock"|Out-Null; Remove-Item "$here\work\prelock\*" -ErrorAction SilentlyContinue
function Step-Align([int]$p,[int]$n){ [int]([math]::Floor(($p+$n-1)/$n)*$n) }
function Step-Vector([byte[]]$b,[int]$p,[int]$flags,[int]$wide,$set){ $sp=@(0,1,2|? { ($flags -shr (4+$_)) -band 1 }); $n=0
  if($sp.Count){ $n=[BitConverter]::ToUInt16($b,$p)+1; $p=Step-Align ($p+3+$n+$b[$p+2]+1) 4 }
  foreach($k in 0,1,2){ if($sp -contains $k){ if($set){ [BitConverter]::GetBytes([single]$set[$k]).CopyTo($b,$p); [BitConverter]::GetBytes([single]$set[$k]).CopyTo($b,$p+4) }; $p+=8 }
    elseif(($flags -shr $k) -band 1){ if($set){ [BitConverter]::GetBytes([single]$set[$k]).CopyTo($b,$p) }; $p+=4 } elseif($set -and [math]::Abs($set[$k]) -gt 1e-4){ throw 'the track has no value to set' } }
  Step-Align ($p+$n*$sp.Count*$(if($wide){2}else{1})) 4 }
function Lock-Weapon([byte[]]$bytes,[int]$src){ $ser=[HKLib.Serialization.hk2018.Binary.HavokBinarySerializer]::new(); $p="$tmp\lock.hkx"; [IO.File]::WriteAllBytes($p,$bytes); $o=$ser.Read($p)
  $k=@($o.m_namedVariants|? m_className -EQ 'hkaAnimationContainer')[0].m_variant; $an=$k.m_animations[0]; $t=[array]::IndexOf(@($k.m_bindings[0].m_transformTrackToBoneIndices),[int16]$LOCK.bone); if($t -lt 0){ return ,$bytes }
  if($an -isnot [HKLib.hk2018.hkaSplineCompressedAnimation] -or $an.m_numberOfFloatTracks){ throw "clip ${src}: unknown layout" }; $b=$an.m_data.ToArray(); $nt=$an.m_numberOfTransformTracks; $moved=@()
  foreach($base in $an.m_blockOffsets){ $q=$base+(Step-Align (4*$nt) 4)
    for($i=0;$i -le $t;$i++){ $m=$b[$base+4*$i]; $ft=$b[$base+4*$i+1]; $fr=$b[$base+4*$i+2]; $fs=$b[$base+4*$i+3]
      if($i -eq $t){ if($ft -shr 4){ $moved+=,@($q,(Step-Vector $b $q $ft ($m -band 3) $LOCK.at)) }; break }
      $q=Step-Vector $b $q $ft ($m -band 3) $null; $kind=($m -shr 2) -band 15; if(($fr -shr 4) -or ($fr -band 15)){ if(!$QS[$kind]){ throw "clip ${src}: rotation kind $kind" } }
      if($fr -shr 4){ $n=[BitConverter]::ToUInt16($b,$q)+1; $q=(Step-Align ($q+3+$n+$b[$q+2]+1) $QA[$kind])+$QS[$kind]*$n } elseif($fr -band 15){ $q=(Step-Align $q $QA[$kind])+$QS[$kind] }
      $q=Step-Vector $b (Step-Align $q 4) $fs (($m -shr 6) -band 3) $null } }
  if(!$moved.Count){ return ,$bytes }
  [IO.File]::WriteAllBytes("$here\work\prelock\$src.hkx",$bytes); foreach($r in $moved){ for($i=$r[0];$i -lt $r[1];$i++){ $an.m_data[$i]=$b[$i] } }
  $ser.Write($o,$p); "   left weapon fixed in the hand: $src"|Write-Host; ,([IO.File]::ReadAllBytes($p)) }
function Add-Clip($a){ $src=$a.MiniHeader.ImportHKXSourceAnimID; $id=1000000000+$src; $f=$mhkx[[int]$src]; if(!$f){ throw "no hkx $src" }
  if(!($a6.Files|? ID -EQ $id)){ $a6.Files.Add([SoulsFormats.BinderFile]::new($f.Flags,$id,('N:\GR\data\INTERROOT_win64\chr\c0000\hkx\a6x_compendium\a{0:000}_{1:000000}.hkx' -f [math]::Floor($src/1e6),($src%1000000)),(Lock-Weapon $f.Bytes $src))) }
  $tae.Animations.Add($a); $src }
function Get-Int2($e,[int]$o){ $y=$e.GetParameterBytes($false); if($y.Length -lt $o+4){ return 0 }; [BitConverter]::ToInt32($y,$o) }
function Remove-Foreign($a){ $drop=@{}; foreach($e in @($a.Events)){ $k=Get-Key $e; if(!$known[$k]){ $a.Events.Remove($e)|Out-Null; $drop[$k]=1 } }; ($drop.Keys|sort) -join ' ' }
# distance a clip moves the character: steps of the root motion times a factor, blending from the first to the second after the last hit
$limit=$cfg.travel; function Get-Factor([float]$m){ if($m -le $limit.free){ return 1.0 }; [math]::Min($limit.max,$limit.free+($m-$limit.free)*$limit.rest)/$m }
function Set-Travel([int]$src,[float]$last){ if($done[$src]){ return }; $done[$src]=1
  $ser=[HKLib.Serialization.hk2018.Binary.HavokBinarySerializer]::new(); $p="$tmp\$src.hkx"; [IO.File]::WriteAllBytes($p,$mhkx[$src].Bytes); $o=$ser.Read($p)
  $m=@($o.m_namedVariants|? m_className -EQ 'hkaAnimationContainer')[0].m_variant.m_animations[0].m_extractedMotion; if(!$m){ return }; $r=$m.m_referenceFrameSamples; $old=@($r|% { $_ }); $x=$old[0].X; $z=$old[0].Z; $n=$old.Count-1
  $cut=[int][math]::Round([math]::Min($last,$m.m_duration)/$m.m_duration*$n); $far=0,0   # farthest point from the start of each part
  for($i=0;$i -le $n;$i++){ $b=$old[$(if($i -le $cut){0}else{$cut})]; $q=[math]::Sqrt([math]::Pow($old[$i].X-$b.X,2)+[math]::Pow($old[$i].Z-$b.Z,2)); $k=[int]($i -gt $cut); if($q -gt $far[$k]){ $far[$k]=$q } }
  $f0=Get-Factor $far[0]; $f1=[math]::Min($f0,(Get-Factor ($far[0]+$far[1]))); if($f0 -eq 1 -and $f1 -eq 1){ return "   travel {0:n1} + {1:n1} m kept" -f $far[0],$far[1] }
  for($i=1;$i -le $n;$i++){ $t=($i-0.5)/$n*$m.m_duration; $b=[math]::Max(0,[math]::Min(1,($t-$last)/0.2)); $f=$f0+($f1-$f0)*$b
    $x+=($old[$i].X-$old[$i-1].X)*$f; $z+=($old[$i].Z-$old[$i-1].Z)*$f; $r[$i]=[Numerics.Vector4]::new($x,$old[$i].Y,$z,$old[$i].W) }
  $ser.Write($o,$p); $mhkx[$src]=[SoulsFormats.BinderFile]::new($mhkx[$src].Flags,$mhkx[$src].ID,$mhkx[$src].Name,[IO.File]::ReadAllBytes($p)); "   travel {0:n1} + {1:n1} m -> {2:n1} + {3:n1} m" -f $far[0],$far[1],($far[0]*$f0),($far[1]*$f1) }
# shortens the distance a clip moves the character: steps of the root motion times a factor, blending from the first to the second after the last hit
function Set-Factor([int]$src,$factor,[float]$last,$side){ if($null -eq $side){ $side=1.0 }; if(!$factor){ $factor=1.0,1.0 }; $k="$($factor -join '/')/$side"; if($k -eq '1/1/1'){ $k='1' }; if($done[$src]){ if($done[$src] -ne $k){ throw "hkx $src needs two different distances" }; return }; $done[$src]=$k; if($k -eq '1'){ return }   # side: share of the sideways travel that stays
  $ser=[HKLib.Serialization.hk2018.Binary.HavokBinarySerializer]::new(); $p="$tmp\$src.hkx"; [IO.File]::WriteAllBytes($p,$mhkx[$src].Bytes); $o=$ser.Read($p)
  $m=@($o.m_namedVariants|? m_className -EQ 'hkaAnimationContainer')[0].m_variant.m_animations[0].m_extractedMotion; $r=$m.m_referenceFrameSamples; $old=@($r|% { $_ }); $x=$old[0].X; $z=$old[0].Z; $n=$old.Count-1
  for($i=1;$i -le $n;$i++){ $t=($i-0.5)/$n*$m.m_duration; $b=[math]::Max(0,[math]::Min(1,($t-$last)/0.2)); $f=$factor[0]+($factor[1]-$factor[0])*$b
    $x+=($old[$i].X-$old[$i-1].X)*$f*$side; $z+=($old[$i].Z-$old[$i-1].Z)*$f; $r[$i]=[Numerics.Vector4]::new($x,$old[$i].Y,$z,$old[$i].W) }
  $ser.Write($o,$p); $mhkx[$src]=[SoulsFormats.BinderFile]::new($mhkx[$src].Flags,$mhkx[$src].ID,$mhkx[$src].Name,[IO.File]::ReadAllBytes($p)) }
function Get-Length([int]$src){ $p="$tmp\len.hkx"; [IO.File]::WriteAllBytes($p,$mhkx[$src].Bytes); @([HKLib.Serialization.hk2018.Binary.HavokBinarySerializer]::new().Read($p).m_namedVariants|? m_className -EQ 'hkaAnimationContainer')[0].m_variant.m_animations[0].m_duration }
# plays an animation at another rate and gives it the wanted speed in m/s. -> new source id
function Set-Speed([int]$src,[int]$new,[float]$speed,$cycle){ $ser=[HKLib.Serialization.hk2018.Binary.HavokBinarySerializer]::new(); $p="$tmp\$new.hkx"; [IO.File]::WriteAllBytes($p,$mhkx[$src].Bytes); $o=$ser.Read($p)
  $an=@($o.m_namedVariants|? m_className -EQ 'hkaAnimationContainer')[0].m_variant.m_animations[0]; $mo=$an.m_extractedMotion; $r=$mo.m_referenceFrameSamples; $n=$r.Count-1; $b=$r[0]; $len=[math]::Sqrt([math]::Pow($r[$n].X-$b.X,2)+[math]::Pow($r[$n].Z-$b.Z,2))
  $t=if($cycle){ [float]$cycle }else{ $len/$speed }; $k=$t/$an.m_duration; $f=$speed*$t/$len
  for($i=0;$i -le $n;$i++){ $r[$i]=[Numerics.Vector4]::new(($b.X+($r[$n].X-$b.X)*$f*$i/$n),$r[$i].Y,($b.Z+($r[$n].Z-$b.Z)*$f*$i/$n),$r[$i].W) }    # even speed, like the game's own clips
  $an.m_duration=$t; $mo.m_duration=$t; $an.m_frameDuration*=$k; $an.m_blockDuration*=$k; $an.m_blockInverseDuration/=$k
  $ser.Write($o,$p); $mhkx[$new]=[SoulsFormats.BinderFile]::new($mhkx[$src].Flags,$mhkx[$src].ID,$mhkx[$src].Name,[IO.File]::ReadAllBytes($p)); @{ rate=$k; cycle=$t; step=$f } }
$walk=Read-Tae $ani 0; foreach($id in $cfg.stance){ $v=$cfg.move."$id"; if($v){ $new=725820000+$id%1000; $z=Set-Speed $v.from $new $v.speed $v.cycle; $k=$z.rate; $t=$z.cycle; $f=$z.step
    if($id -lt 20100){ $a=$mst.Animations|? ID -EQ $id; $r=$k; $s=0 }    # walking: the source's events on the same animation, only quicker
    else { $a=$walk.Animations|? ID -EQ $id; $g=($a.Events|? { $_.Type -eq 129 -and (Get-Int2 $_ 4) -eq 111111111 }).EndTime; $r=$t/$g; $q=($a.Events|? { $_.Type -eq 129 -and (Get-Int2 $_ 0) -eq 8 }|measure StartTime -Minimum).Minimum; $s=$v.contact*$k-0.03-$q*$r }   # running: the game's events, steps moved to where the feet land
    foreach($e in $a.Events){ $w=$e.EndTime-$e.StartTime; if($id -ge 20100 -and $w -lt 0.18){ $e.StartTime=(($e.StartTime*$r+$s)%$t+$t)%$t; $e.EndTime=$e.StartTime+$w } elseif($id -lt 20100 -and $e.StartTime -gt 0){ $e.StartTime*=$r; $e.EndTime=$e.StartTime+$w } elseif($e.EndTime -lt 2.65 -and $e.Type -in 129,133){ $e.EndTime=$t } }
    $h=[SoulsFormats.TAE+Animation+AnimMiniHeader+Standard]::new(); $h.ImportsHKX=$true; $h.ImportHKXSourceAnimID=$new; $a.MiniHeader=$h; $d=Remove-Foreign $a; $src=Add-Clip $a
    "move a723_{0:000000} <- {1} ; cycle {2:n2} s, rate x{3:n2}, step length x{4:n2} ; {5} events ; removed {6}" -f $id,$v.from,$t,(1/$k),$f,$a.Events.Count,$d; continue }
  $a=$mst.Animations|? ID -EQ $id; $d=Remove-Foreign $a; $src=Add-Clip $a; "stance a723_{0:000000} <- {1} ; {2} events ; removed {3}" -f $id,$src,$a.Events.Count,$d }
# guard: the game's events on the Isshin skeleton animation. Events that last to the end of the vanilla clip are stretched to the end of the new one.
$v0=Read-Tae $ani 0; $STOP=@{}; foreach($g in $cfg.stop.PSObject.Properties){ $STOP[[int]$g.Name]=1 }
foreach($g in @($cfg.guard.PSObject.Properties)+@($cfg.stop.PSObject.Properties)){ $a=$v0.Animations|? ID -EQ ([int]$g.Name); $len=Get-Length $g.Value; $end=($a.Events|? Type -EQ 0|? { [BitConverter]::ToInt32($_.GetParameterBytes($false),0) -eq 3 }|measure EndTime -Maximum).Maximum; if(!$end){ $end=($a.Events|? Type -EQ 0|measure EndTime -Maximum).Maximum }
  if(!$STOP[[int]$g.Name]){ foreach($e in $a.Events){ if($e.Type -in 0,320 -and $e.EndTime -ge $end-0.05 -and $e.EndTime -lt $len){ $e.EndTime=$len } } }
  $a.MiniHeader=[SoulsFormats.TAE+Animation+AnimMiniHeader+Standard]::new(); $a.MiniHeader.ImportsHKX=$true; $a.MiniHeader.ImportHKXSourceAnimID=$g.Value
  $w=$cfg.deflect."$($a.ID)"; if($w){ Add-Event $a 0 0.33 66 (Get-Ints 9000050 0 0 0); Add-Event $a 0 0.33 67 (Get-Ints 175 0 0 0); Add-Event $a 0 $w 66 (Get-Ints 102001 0 0 0) }   # 102001 = the game's own perfect guard
  $src=Add-Clip $a; "guard a723_{0:000000} <- {1} ; {2} events ; vanilla {3:n2}s new {4:n2}s" -f $a.ID,$src,$a.Events.Count,$end,$len }
# ---- moves of Nexus 5016
$vb=Read-Binder "$Moves\chr\c0000.anibnd.dcx"; $vt=@{}; $own=@{}
foreach($n in (Get-ChildItem "$Moves\chr\c0000*.anibnd.dcx")){ foreach($f in (Read-Binder $n.FullName).Files){ if($f.ID -ge 1000000000 -and $f.Name -match '\.hkx$'){ $own[[int]($f.ID-1000000000)]=$f } } }
function Get-Anim([int]$c,[int]$id){ if(!$vt[$c]){ $vt[$c]=Read-Tae $vb $c }; $vt[$c].Animations|? ID -EQ $id }
function Find-Hkx([int]$c,[int]$id){ for($k=0;$k -lt 8;$k++){ if($own[$c*1000000+$id]){ return $c*1000000+$id }; $h=(Get-Anim $c $id).MiniHeader; $t=if($h.PSObject.Properties['ImportHKXSourceAnimID']){ $h.ImportHKXSourceAnimID }else{ $h.ImportFromAnimID }; if($t -le 0){ break }; $c=[math]::Floor($t/1e6); $id=$t%1000000 }; throw "no skeleton animation for $c $id" }
# judges of the source weapon: below 200 the sword (right hand), from 200 on the spear (left hand). -1 = helper hit without damage, dropped.
$JUDGE=@{ 0='R',0; 10='R',10; 20='R',20; 30='R',30; 40='R',40; 100='R',100; 105='R',105; 200='L',100; 210='L',110; 305='L',105; 315='L',115; 320='L',110; 330='L',110; 360='L',115; 3021='R',105; 3025='R',105; 3050='L',105; 3100=-1; 3101=-1; 3105=-1 }
$FREE=@{ 310=7601; 340=7602; 170=7603; 171=7604; 3020=7605; 3023=7607; 3024=7608; 3027=7610; 3690=7612 }; $HELPER=3096,3097,3098,3102,3103,3104    # rows made by params.py ; voice and stagger helpers of the source mod
$DUMMY=@{ 10303=10100; 12100=20100; 12301=20100; 12312=20100; 12300=20300; 12120=20120; 12122=20122; 13130=20; 311=20100; 998=950 }   # points of its one weapon model: sword (10xxx), spear (12xxx), pistol (13xxx) ; 2xxxx = left weapon ; game weapons: 100 tip, 110 middle, 120 hilt, 300 start of the blade
# effects that exist: the source mod's pack and the game's common pack (er-analysis-tools\scripts\extract.ps1 /sfx/sfxbnd_commoneffects.ffxbnd.dcx)
foreach($f in @((Read-Binder "$Moves\..\sfx\sfxbnd_c8000.ffxbnd.dcx").Files)+@((Read-Binder "$root\extracted\sfx\sfxbnd_commoneffects.ffxbnd.dcx").Files)){ if($f.Name -match 'f(\d{9})\.fxr$'){ $sfx=[int]$matches[1]; foreach($l in 16,32){ $known["96/${l}:$sfx"]=1 } } }
foreach($id in 9000027,9000031,9000039,9000040,9000049,9000050,9000052,9000053,9000090,9000810,9000811,9000899){ foreach($l in 4,8,16){ $known["66/${l}:$id"]=1 } }
function Set-Int($y,[int]$o,[int]$v){ [BitConverter]::GetBytes($v).CopyTo($y,$o) }
function Get-Int($e,[int]$o){ [BitConverter]::ToInt32($e.GetParameterBytes($false),$o) }
# events of a 5016 clip for our two weapons. Returns the time of the last hit and the list of hits
function Convert-Events($a,$m){ $last=0.0; $hits=@()
  foreach($e in @($a.Events)){ $y=$e.GetParameterBytes($false); $drop=$false
    if($e.Type -eq 1){ $j=[BitConverter]::ToInt32($y,8); if($j -eq 3690){ Set-Int $y 8 $FREE[$j] } else { $t=$JUDGE[$j]; if($null -eq $t){ throw "judge $j in $($m.id)" }; if($t -is [int]){ $drop=$true } else {
        $L=$t[0] -eq 'L'; if($j -eq 3050){ $z=[byte[]]$y.Clone(); Set-Int $z 4 1; Set-Int $z 8 7611; Set-Int $z 12 $SOURCE.L; Add-Event $a $e.StartTime $e.EndTime 1 $z }
        Set-Int $y 4 ([int]$L); Set-Int $y 8 $t[1]; Set-Int $y 12 $SOURCE[$t[0]]; if($e.StartTime -gt $last){ $last=$e.StartTime }; $hits+="{0:n2}{1}{2}" -f $e.StartTime,$t[0],$t[1] } } }
    elseif($e.Type -eq 2){ $j=[BitConverter]::ToInt32($y,8); if($j -in $HELPER){ $drop=$true } elseif($FREE[$j]){ Set-Int $y 8 $FREE[$j]; $q=[BitConverter]::ToInt32($y,0); if($q -eq 13130){ Set-Int $y 0 80 }elseif($DUMMY[$q]){ Set-Int $y 0 $DUMMY[$q] }; if($j -notin 170,171){ if($e.StartTime -gt $last){ $last=$e.StartTime }; $hits+="{0:n2}*{1}" -f $e.StartTime,$FREE[$j] } } else { throw "bullet judge $j in $($m.id)" } }
    elseif($e.Type -eq 96){ $q=[BitConverter]::ToInt32($y,4); if($DUMMY[$q]){ Set-Int $y 4 $DUMMY[$q] } }
    elseif($e.Type -eq 66 -and [BitConverter]::ToInt32($y,0) -ge 9003000 -and [BitConverter]::ToInt32($y,0) -lt 9005000){ $known["66/$($y.Length):$([BitConverter]::ToInt32($y,0))"]=1 }   # markers the follow-ups are chosen by
    elseif($e.Type -eq 330 -and $m.free){ $drop=$true }
    if($drop){ $a.Events.Remove($e)|Out-Null } else { $e.SetParameterBytes($false,$y) } }
  @{ last=$last; hits=$hits } }
# ---- events named in moves.json: taken as they are from the game's own clips (the shot of a skill, the sheathed weapon while drinking), or built from numbers
$EV=@{}; foreach($p in $cfg.events.PSObject.Properties){ $v=$p.Value
  if($v.copy){ $c=$v.copy; $e=(Read-Tae $ani $c[0]).Animations|? ID -EQ $c[1]|% Events|? { $_.Type -eq $c[2] -and ($c.Count -lt 4 -or (Get-Int $_ 8) -eq $c[3]) }|select -First 1; if(!$e){ throw "the game has no event for $($p.Name)" }
    $EV[$p.Name]=@{ type=[int]$c[2]; bytes=[byte[]]$e.GetParameterBytes($false).Clone() } }
  else { $y=[byte[]]::new(4*$v.ints.Count); for($i=0;$i -lt $v.ints.Count;$i++){ Set-Int $y (4*$i) $v.ints[$i] }; $EV[$p.Name]=@{ type=[int]$v.type; bytes=$y } } }
function Set-Extra($a,$m){ $out=@()
  foreach($d in $m.drop){ $o=if($d[0] -in 1,2){ 8 }else{ 0 }; $hit=@($a.Events|? { $_.Type -eq $d[0] -and ($d.Count -lt 2 -or (Get-Int $_ $o) -eq $d[1]) }); if(!$hit.Count){ throw "nothing to drop in $($m.id): $($d -join ' ')" }
    foreach($e in $hit){ $a.Events.Remove($e)|Out-Null }; $out+="-$($d -join ':')x$($hit.Count)" }
  foreach($x in $m.add){ $v=$EV[$x[2]]; if(!$v){ throw "no event named $($x[2])" }; Add-Event $a $x[0] $x[1] $v.type ([byte[]]$v.bytes.Clone()); $out+="+$($x[2])@$($x[0])" }
  $out -join ' ' }
# ---- moves of Nexus 5143: its own effects. Hits are ours, by weapon: moves.json.   from = the clip of another slot of that mod
$SHOT=@{}
foreach($m in $cfg.attacks|? { !$_.mod }){
  $a=if($m.from){ (Read-Tae $mb 723).Animations|? ID -EQ $m.from }else{ $mtae.Animations|? ID -EQ $m.id }; if(!$a){ throw "no clip for $($m.id)" }; $a.ID=$m.id; $last=0.0; $shots=@()
  if($m.hkx){ $a.MiniHeader.ImportHKXSourceAnimID=$m.hkx }   # an animation of that mod no move of it uses: the events of the clip 'from', 'shift' seconds later
  if($null -ne $m.side){ $o=[int]$a.MiniHeader.ImportHKXSourceAnimID; $n=$o+900000; if($mhkx[$n] -or ($a6.Files|? ID -EQ (1000000000+$n))){ throw "hkx number $n is taken" }   # its own copy of the animation: another move uses the same one with its sideways travel
    $f=$mhkx[$o]; $mhkx[$n]=[SoulsFormats.BinderFile]::new($f.Flags,1000000000+$n,$f.Name,[byte[]]$f.Bytes.Clone()); $a.MiniHeader.ImportHKXSourceAnimID=$n }
  if($m.shift){ foreach($e in $a.Events){ if($e.StartTime -gt 0){ $e.StartTime+=$m.shift }; if($e.EndTime -lt 90){ $e.EndTime+=$m.shift } } }   # from: a fresh copy, the same clip may serve several slots
  foreach($e in @($a.Events|? Type -in 1,2,5)){ $y=$e.GetParameterBytes($false); $j=if($e.Type -eq 2){ $SHOT[[BitConverter]::ToInt32($y,8)] }
    if($j){ Set-Int $y 8 $j; $e.SetParameterBytes($false,$y); $shots+="{0:n2}*{1}" -f $e.StartTime,$j; if($e.StartTime -gt $last){ $last=$e.StartTime } } else { $a.Events.Remove($e)|Out-Null } }
  foreach($e in @($a.Events|? Type -EQ 96)){ $y=$e.GetParameterBytes($false); $q=[BitConverter]::ToInt32($y,4); if($DUMMY[$q]){ Set-Int $y 4 $DUMMY[$q]; $e.SetParameterBytes($false,$y) } }
  if($m.hold){ foreach($e in @($a.Events|? { $_.Type -in 66,67 -and (Get-Int $_ 0) -eq 100280 })){ $a.Events.Remove($e)|Out-Null }; Add-Event $a 0 $m.hold 67 (Get-Ints 100280 0 0 0) }
  $d=Remove-Foreign $a
  foreach($h in $m.hits){ $y=[byte[]]::new(16); $L=$h[2] -eq 'L'; [BitConverter]::GetBytes([int]$(if($L){1}else{0})).CopyTo($y,4); [BitConverter]::GetBytes([int]$h[3]).CopyTo($y,8); [BitConverter]::GetBytes([int]$SOURCE[$h[2]]).CopyTo($y,12)
    Add-Event $a $h[0] $h[1] 1 $y; if($h[0] -gt $last){ $last=$h[0] }; if($L -and $h[3] -lt 7000){ Add-Event $a ($h[0]) ($h[0]+0.1) 129 $lsnd.GetParameterBytes($false) } }
  $x=Set-Extra $a $m
  Set-Factor $a.MiniHeader.ImportHKXSourceAnimID $m.travel $last $m.side; $src=Add-Clip $a; "a723_{0:000000} <- {1} ; {2} events ; shots {3} ; removed {4} ; {5}" -f $m.id,$src,$a.Events.Count,($shots -join ' '),$d,$x
}
# ---- moves of Nexus 5016 that have their own state
$air=(Read-Tae $ani 0).Animations|? ID -EQ 202000|% Events|? { $_.Type -eq 0 -and (Get-Int $_ 0) -eq 27 }|select -First 1
$seen=@{}; foreach($m in $cfg.attacks|? mod){ $a=Get-Anim $m.mod[0] $m.mod[1]; if(!$a){ throw "no clip $($m.id)" }; $key=Find-Hkx $m.mod[0] $m.mod[1]
  $z=Convert-Events $a $m; $last=$z.last; $hits=$z.hits
  $w=$cfg.deflect."$($m.id)"; if($w){ Add-Event $a 0 $w 66 (Get-Ints 102001 0 0 0) }
  if($m.hover){ foreach($f in 27,28){ $y=[byte[]]$air.GetParameterBytes($false).Clone(); Set-Int $y 0 $f; Add-Event $a $m.start ($m.start+$m.hover) 0 $y } }   # flags of the game's own jump: 27 no gravity, 28 not bound to the ground
  $d=Remove-Foreign $a; $x=Set-Extra $a $m; $src=725600000+$key%100000; if($seen[$src] -and $seen[$src] -ne $key){ throw "two animations want $src" }; $seen[$src]=$key
  if(!$mhkx[$src]){ $mhkx[$src]=$own[$key] }; $h=[SoulsFormats.TAE+Animation+AnimMiniHeader+Standard]::new(); $h.ImportsHKX=$true; $h.ImportHKXSourceAnimID=$src; $a.MiniHeader=$h; $a.ID=$m.id
  $tr=if(!$m.keep){ Set-Travel $src $last }; $null=Add-Clip $a; "{0} a723_{1:000000} <- {2} {3} ; {4} events ; hits {5} ; removed {6}" -f $m.state,$m.id,$key,$m.what,$a.Events.Count,($hits -join ' '),$d; if($x){ "   $x" }; $tr }
$byid=[Comparison[SoulsFormats.BinderFile]]{ param($x,$y) $x.ID.CompareTo($y.ID) }
$a6.Files.Sort($byid); $ani.Files.Add([SoulsFormats.BinderFile]::new($tf.Flags,5000723,($tf.Name -replace 'a757','a723'),$tae.Write())); $ani.Files.Sort($byid)
$ani.Write("$here\build\chr\c0000.anibnd.dcx",$dcxDflt); $a6.Write("$here\build\chr\c0000_a6x.anibnd.dcx",$dcxDflt)

# effects: the source mod's own pack without the four files the game already has
New-Item -ItemType Directory -Force "$here\build\sfx"|Out-Null; $fx=Read-Binder "$Moves\..\sfx\sfxbnd_c8000.ffxbnd.dcx"; foreach($f in @($fx.Files)){ if([IO.Path]::GetFileName($f.Name) -match '^(f000000001\.|s00001_a|s40021_[an])'){ $fx.Files.Remove($f)|Out-Null } }
$n=($fx.Files|measure ID -Maximum).Maximum; $l=($fx.Files|? Name -match 'ffxreslist$'|measure ID -Maximum).Maximum; $x=($fx.Files|? Name -match 'fxr$'|measure ID -Maximum).Maximum
$fx.Files.Sort($byid)
$fx.Write("$here\build\sfx\sfxbnd_c8000.ffxbnd.dcx",$dcxDflt); "effects $($fx.Files.Count)"
