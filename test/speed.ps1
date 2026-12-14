# walk / run / sprint of the build against the game's own clips: metres per second, and which effects each move has
. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'; Import-HKLib
$h=Split-Path $PSScriptRoot; $tmp="$h\work\speed.hkx"; $v=Read-Binder "$root\extracted\chr\c0000_a00_hi.anibnd.dcx"; $c=($v.Files|? Name -match 'compendium$')[0]; [IO.File]::WriteAllBytes("$h\work\a00.compendium",$c.Bytes)
$s0=[HKLib.Serialization.hk2018.Binary.HavokBinarySerializer]::new(); $s1=[HKLib.Serialization.hk2018.Binary.HavokBinarySerializer]::new(); $s1.LoadCompendium("$h\work\a00.compendium")
function Get-Motion($ser,$bytes){ [IO.File]::WriteAllBytes($tmp,$bytes); $a=@($ser.Read($tmp).m_namedVariants|? m_className -EQ 'hkaAnimationContainer')[0].m_variant.m_animations[0]; $m=$a.m_extractedMotion; $r=$m.m_referenceFrameSamples; $n=$r.Count-1
  [pscustomobject]@{ T=$a.m_duration; X=($r[$n].X-$r[0].X)/$m.m_duration; Z=($r[$n].Z-$r[0].Z)/$m.m_duration; F=$a.m_frameDuration*($a.m_numFrames-1); B=$a.m_blockDuration*$a.m_blockInverseDuration } }
$t=Read-Tae (Read-Binder "$h\build\chr\c0000.anibnd.dcx") 723; $k=Read-Binder "$h\build\chr\c0000_a6x.anibnd.dcx"; $bad=0
foreach($i in 20000,20001,20002,20003,20100,20101,20102,20103,20200){ $a=$t.Animations|? ID -EQ $i; $n=Get-Motion $s0 ($k.Files|? ID -EQ (1000000000+$a.MiniHeader.ImportHKXSourceAnimID)).Bytes; $o=Get-Motion $s1 ($v.Files|? Name -match "a000_0$i\.hkx$").Bytes
  $ok=[math]::Abs($n.X-$o.X) -lt 0.03 -and [math]::Abs($n.Z-$o.Z) -lt 0.03 -and [math]::Abs($n.F-$n.T) -lt 0.002 -and [math]::Abs($n.B-1) -lt 0.001; if(!$ok){ $bad++ }
  $st=($a.Events|? { $_.Type -eq 129 -and [BitConverter]::ToInt32($_.GetParameterBytes($false),0) -in 8,15 }|% { '{0:n2}' -f $_.StartTime }) -join ' '; "{0} game x {1:n2} z {2:n2} ; mod x {3:n2} z {4:n2} m/s cycle {5:n2} steps {6} {7}" -f $i,$o.X,$o.Z,$n.X,$n.Z,$n.T,$st,$(if($ok){'ok'}else{'BAD'}) }
"speed bad $bad"
# effects: known id, and a point that exists on the body or on ordinary weapons
$have=@{}; foreach($p in "$h\build\sfx\sfxbnd_c8000.ffxbnd.dcx","$root\extracted\sfx\sfxbnd_commoneffects.ffxbnd.dcx"){ foreach($f in (Read-Binder $p).Files){ if($f.Name -match 'f(\d{9})\.fxr$'){ $have[[int]$matches[1]]=1 } } }
$own=@{}; $pt=@{}; foreach($f in (Read-Binder "$h\base\chr\c0000.anibnd.dcx").Files|? Name -match 'tae$'){ foreach($a in [SoulsFormats.TAE]::Read($f.Bytes).Animations){ foreach($e in $a.Events|? Type -EQ 96){ $y=$e.GetParameterBytes($false); $own[[BitConverter]::ToInt32($y,0)]=1; $pt[[BitConverter]::ToInt32($y,4)]=1 } } }
$body=@{}; foreach($f in (Read-Binder "$root\extracted\chr\c0000.chrbnd.dcx").Files|? Name -match 'flver$'){ foreach($d in [SoulsFormats.FLVER2]::Read($f.Bytes).Dummies){ $body[[int]$d.ReferenceID]=1 } }
foreach($a in $t.Animations|? ID -ge 32000){ $l=@{}; foreach($e in $a.Events|? Type -EQ 96){ $y=$e.GetParameterBytes($false); $i=[BitConverter]::ToInt32($y,0); $d=[BitConverter]::ToInt32($y,4); $l["$i@$d"+$(if(!$have[$i] -and !$own[$i]){' NO-EFFECT'})+$(if(!$pt[$d] -and !$body[$d]){' NO-POINT'})]=1 }
  $b=($a.Events|? { $_.Type -in 1,2 }|sort StartTime|% { $y=$_.GetParameterBytes($false); "{0}{1:n2}:{2}" -f $(if($_.Type -eq 2){'*'}),$_.StartTime,[BitConverter]::ToInt32($y,8) }) -join ' '; "$($a.ID) hits $b | $(($l.Keys|sort) -join '  ')" }
