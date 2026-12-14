# Makes the smallest pack that plays the same: release\ (the files) and release\..\<name>.zip
#   - the effect pack keeps only the effects something of the mod names (a clip event, a bullet, a status effect, another kept effect) and the textures / models those list
#   - every archive is written with the game's own compression (Kraken) instead of deflate
#   release.ps1            after build.ps1
$ErrorActionPreference='Stop'
. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'
$h=$PSScriptRoot; $out="$h\release"; if(Test-Path $out){ Remove-Item $out -Recurse -Force }; $krak=([SoulsFormats.BND4]::Read("$h\base\chr\c0000.anibnd.dcx")).Compression
function Get-Ints([byte[]]$y,$set){ for($i=0;$i+4 -le $y.Length;$i+=4){ $v=[BitConverter]::ToInt32($y,$i); if($set.ContainsKey($v)){ $set[$v]=1 } } }
$fx=Read-Binder "$h\build\sfx\sfxbnd_c8000.ffxbnd.dcx"; $ids=@{}; $fxr=@{}; foreach($f in $fx.Files|? Name -match 'f(\d+)\.fxr$'){ $n=[int]([regex]::Match($f.Name,'f(\d+)\.fxr$').Groups[1].Value); $ids[$n]=0; $fxr[$n]=$f }
# named by clips: every event of every clip table of the built animation pack
$ani=Read-Binder "$h\build\chr\c0000.anibnd.dcx"; foreach($f in $ani.Files|? Name -match '\.tae$'){ foreach($a in ([SoulsFormats.TAE]::Read($f.Bytes)).Animations){ foreach($e in $a.Events){ Get-Ints $e.GetParameterBytes($false) $ids } } }
# named by params: bullets, status effects and their visuals, attacks (whole tables: a number that only looks like an effect keeps one effect too many, never one too few)
$reg=Open-Regulation "$h\build\regulation.bin"; foreach($f in $reg.Files|? Name -match '\\(Bullet|SpEffectVfxParam|SpEffectParam|AtkParam_Pc|HitEffectSfxParam|BehaviorParam_PC|EquipParamWeapon|SwordArtsParam)\.param$'){ Get-Ints $f.Bytes $ids }
# named by a kept effect
do{ $more=0; foreach($n in @($ids.Keys|? { $ids[$_] -eq 1 })){ $ids[$n]=2; $before=($ids.Values|? { $_ -ge 1 }).Count; Get-Ints $fxr[$n].Bytes $ids; if(($ids.Values|? { $_ -ge 1 }).Count -gt $before){ $more=1 } } }while($more)
$keep=@($ids.Keys|? { $ids[$_] -ge 1 })
# textures and models: named s<number>... ; an effect names them by that number (as an integer or a float) and in its resource list. One that only dropped effects name goes; one nothing names stays.
$res=@{}; foreach($f in $fx.Files){ $nm=[IO.Path]::GetFileName($f.Name); if($nm -match '^s(\d+)'){ $res[[int]$Matches[1]]=@{ kept=0; dropped=0 } } }
$lists=@{}; foreach($f in $fx.Files|? Name -match 'f(\d+)\.ffxreslist$'){ $lists[[int]([regex]::Match($f.Name,'f(\d+)\.').Groups[1].Value)]=[Text.Encoding]::ASCII.GetString($f.Bytes) }
foreach($n in $fxr.Keys){ $y=$fxr[$n].Bytes; $seen=@{}; for($i=0;$i+4 -le $y.Length;$i+=4){ $v=[BitConverter]::ToInt32($y,$i); if($res.ContainsKey($v)){ $seen[$v]=1 }; $q=[BitConverter]::ToSingle($y,$i); if($q -gt 0 -and $q -lt 1e7 -and $q -eq [math]::Floor($q) -and $res.ContainsKey([int]$q)){ $seen[[int]$q]=1 } }
  foreach($m in [regex]::Matches("$($lists[$n])",'s(\d+)')){ $v=[int]$m.Groups[1].Value; if($res.ContainsKey($v)){ $seen[$v]=1 } }
  foreach($v in $seen.Keys){ if($ids[$n] -ge 1){ $res[$v].kept++ } else { $res[$v].dropped++ } } }
$gone=0; foreach($f in @($fx.Files)){ $nm=[IO.Path]::GetFileName($f.Name)
  $ok=if($nm -match '^f(\d+)\.(fxr|ffxreslist)$'){ $ids[[int]$Matches[1]] -ge 1 } elseif($nm -match '^s(\d+)'){ $r=$res[[int]$Matches[1]]; $r.kept -gt 0 -or $r.dropped -eq 0 } else { $true }
  if(!$ok){ $fx.Files.Remove($f)|Out-Null; $gone+=$f.Bytes.Length } }
"textures and models: $(($res.Values|? { $_.kept -gt 0 }).Count) used, $(($res.Values|? { $_.kept -eq 0 -and $_.dropped -gt 0 }).Count) only by dropped effects, $(($res.Values|? { $_.kept -eq 0 -and $_.dropped -eq 0 }).Count) named by nothing (kept)"
"effects kept $($keep.Count) of $($ids.Count) ; files left $($fx.Files.Count) ; {0:n1} MB of data taken out" -f ($gone/1MB)
New-Item -ItemType Directory -Force "$out\sfx","$out\chr","$out\action\script"|Out-Null; $fx.Write("$out\sfx\sfxbnd_c8000.ffxbnd.dcx",$krak)
foreach($n in 'c0000.anibnd.dcx','c0000_a6x.anibnd.dcx','c0000.behbnd.dcx'){ $b=[SoulsFormats.BND4]::Read("$h\build\chr\$n"); $b.Write("$out\chr\$n",$krak)
  $x=[SoulsFormats.BND4]::Read("$out\chr\$n"); $y=[SoulsFormats.BND4]::Read("$h\build\chr\$n"); if($x.Files.Count -ne $y.Files.Count){ throw "$n" }
  for($i=0;$i -lt $x.Files.Count;$i++){ if($x.Files[$i].ID -ne $y.Files[$i].ID -or $x.Files[$i].Name -ne $y.Files[$i].Name -or ![Linq.Enumerable]::SequenceEqual([byte[]]$x.Files[$i].Bytes,[byte[]]$y.Files[$i].Bytes)){ throw "$n differs at $i" } } }
Copy-Item "$h\build\regulation.bin" "$out\regulation.bin"; Copy-Item "$h\build\action\*.txt" "$out\action\"; Copy-Item "$h\build\action\script\c0000.hks" "$out\action\script\"
"kept effects: $(($keep|sort) -join ' ')"
foreach($f in Get-ChildItem $out -Recurse -File){ $o="$h\build\"+$f.FullName.Substring($out.Length+1); "{0,10:n0} <- {1,10:n0}  {2}" -f $f.Length,(Get-Item $o).Length,$f.FullName.Substring($out.Length+1) }
"total {0:n1} MB <- {1:n1} MB" -f ((Get-ChildItem $out -Recurse -File|measure Length -Sum).Sum/1MB),((Get-ChildItem "$h\build" -Recurse -File|measure Length -Sum).Sum/1MB)
