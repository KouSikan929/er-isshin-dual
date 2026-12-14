# Builds everything into build\.   build.ps1 <unpacked mod 5143 folder> <unpacked mod 5016 "mod" folder>
#   Without arguments: the copies of the files it reads from those two mods in source\
param([string]$Mod="$PSScriptRoot\source\5143",[string]$Moves="$PSScriptRoot\source\5016\mod")
$ErrorActionPreference='Stop'; $env:DOTNET_ReadyToRun='0'; $t='D:\game_demo\er-analysis-tools'; $pw="$t\runtime\pwsh\pwsh.exe"; $h=$PSScriptRoot; New-Item -ItemType Directory -Force "$h\work","$h\build\action\script","$h\build\chr","$h\build\sfx"|Out-Null
function Invoke-Step($exe,$a){ & $exe @a; if($LASTEXITCODE){ throw "failed: $a" } }
Invoke-Step $pw @('-NoProfile','-File',"$h\params.ps1",$Moves,$Mod)
Invoke-Step $pw @('-NoProfile','-File',"$h\anim.ps1",$Mod,$Moves)
$gi=@('-NoProfile','-File',"$t\scripts\graph_io.ps1")
Invoke-Step $pw ($gi+@('extract',"$h\base\chr\c0000.behbnd.dcx","$h\work\vanilla.hkx"))
Invoke-Step $pw ($gi+@('toxml',"$h\work\vanilla.hkx","$h\work\vanilla.xml"))
Invoke-Step "$t\run-python.cmd" @("$h\graph.py","$h\work\vanilla.xml","$h\work\new.xml")
Invoke-Step $pw ($gi+@('tohkx',"$h\work\new.xml","$h\work\new.hkx"))
Invoke-Step $pw ($gi+@('pack',"$h\base\chr\c0000.behbnd.dcx","$h\work\new.hkx","$h\build\chr\c0000.behbnd.dcx"))
Invoke-Step "$t\run-python.cmd" @("$h\script.py")
Invoke-Step "$t\run-python.cmd" @("$h\names.py")
Get-ChildItem "$h\build" -Recurse -File|% { "$($_.Length) $($_.FullName)" }
