# skeleton animations this mod adds (build\chr\c0000_a6x) -> work\clips\<id>.bin + .json, and the ones anim.ps1 changed as they were before (work\prelock) -> <id>.pre.*   For test\weapon_lock.py
. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'; Import-HKLib; $h=Split-Path $PSScriptRoot; $Out="$h\work\clips"; New-Item -ItemType Directory -Force $Out|Out-Null; Remove-Item "$Out\*"; $tmp="$Out\tmp.hkx"
$base=@{}; foreach($f in (Read-Binder "$h\base\chr\c0000_a6x.anibnd.dcx").Files){ $base[$f.ID]=1 }
$ser=[HKLib.Serialization.hk2018.Binary.HavokBinarySerializer]::new()
function Dump($bytes,$name){ [IO.File]::WriteAllBytes($tmp,$bytes); $k=@($ser.Read($tmp).m_namedVariants|? m_className -EQ 'hkaAnimationContainer')[0].m_variant; $a=$k.m_animations[0]; $b=$k.m_bindings[0]
  [IO.File]::WriteAllBytes("$Out\$name.bin",$a.m_data.ToArray()); $mo=$a.m_extractedMotion; $ref=@(); if($mo -and $mo.m_referenceFrameSamples){ foreach($v in $mo.m_referenceFrameSamples){ $ref+=,@($v.X,$v.Y,$v.Z,$v.W) } }
  [ordered]@{ name=$name; from='x'; frames=$a.m_numFrames; blocks=$a.m_numBlocks; maxFrames=$a.m_maxFramesPerBlock; maskSize=$a.m_maskAndQuantizationSize; frameDuration=$a.m_frameDuration; duration=$a.m_duration; tracks=$a.m_numberOfTransformTracks; floats=$a.m_numberOfFloatTracks; blockOffsets=@($a.m_blockOffsets); bones=@($b.m_transformTrackToBoneIndices); ref=$ref }|ConvertTo-Json -Depth 5 -Compress|Set-Content "$Out\$name.json" -Encoding utf8 }
$n=0; foreach($f in (Read-Binder "$h\build\chr\c0000_a6x.anibnd.dcx").Files|? { $_.ID -ge 1000000000 -and !$base[$_.ID] -and $_.Name -match 'hkx$' }){ Dump $f.Bytes "$($f.ID-1000000000)"; $n++ }
$p=0; foreach($f in Get-ChildItem "$h\work\prelock\*.hkx"){ Dump ([IO.File]::ReadAllBytes($f.FullName)) "$($f.BaseName).pre"; $p++ }
Remove-Item $tmp; "$n clips of the build, $p as they were before the left weapon was fixed"
