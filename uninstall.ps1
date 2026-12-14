# 卸载：本 mod 新增的动画、参数和特效文件进回收站，玩家脚本换回安装前的版本（只含左手战技 mod）
$ErrorActionPreference='Stop'; $dst='D:\soulmod\mod'
if(Get-Process eldenring -ErrorAction SilentlyContinue){ throw '请先退出艾尔登法环' }
Add-Type -AssemblyName Microsoft.VisualBasic
foreach($n in 'chr\c0000.anibnd.dcx','chr\c0000_a6x.anibnd.dcx','chr\c0000.behbnd.dcx','action\eventnameid.txt','action\statenameid.txt','action\variablenameid.txt','regulation.bin','sfx\sfxbnd_c8000.ffxbnd.dcx'){ if(Test-Path "$dst\$n"){ [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile("$dst\$n",'OnlyErrorDialogs','SendToRecycleBin') } }
Copy-Item "$PSScriptRoot\base\script\c0000.hks" "$dst\action\script\c0000.hks" -Force
'已恢复到安装前的状态'
