# 安装：先备份 D:\soulmod\mod 里会被覆盖的文件，再复制 build\
param([string]$From='release')   # release = 精简后的发布版（release.ps1 生成）；build = 构建直接产出的完整版
$ErrorActionPreference='Stop'; $dst='D:\soulmod\mod'; $src="$PSScriptRoot\$From"; if(!(Test-Path "$src\regulation.bin")){ throw "没有 $From 文件夹，先运行 build.ps1 / release.ps1" }
if(Get-Process eldenring -ErrorAction SilentlyContinue){ throw '请先退出艾尔登法环' }
$bk="$PSScriptRoot\backup\" + (Get-Date -Format 'yyyyMMdd-HHmmss')
foreach($f in Get-ChildItem $src -Recurse -File){ $rel=$f.FullName.Substring($src.Length+1); $to="$dst\$rel"
  if(Test-Path -LiteralPath $to){ New-Item -ItemType Directory -Force (Split-Path "$bk\$rel")|Out-Null; Copy-Item -LiteralPath $to "$bk\$rel" }
  New-Item -ItemType Directory -Force (Split-Path $to)|Out-Null; Copy-Item -LiteralPath $f.FullName $to -Force
  if((Get-FileHash -LiteralPath $to).Hash -ne (Get-FileHash -LiteralPath $f.FullName).Hash){ throw "copy failed: $rel" }; "installed $rel" }
"backup: $bk"
