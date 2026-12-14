# motion values, poise and stamina numbers of every judge the moves use, for one weapon of each class (reads release\regulation.bin)
. 'D:\game_demo\er-analysis-tools\scripts\env.ps1'
$h='D:\game_demo\er-isshin-dual'; $r=Open-Regulation "$h\release\regulation.bin"
$atk=@{}; (Open-Param $r 'AtkParam_Pc').Rows|% { $atk[$_.ID]=$_ }; $beh=@{}; (Open-Param $r 'BehaviorParam_PC').Rows|% { $beh[$_.ID]=$_ }
$names=@{}; $b=Read-Binder 'D:\game_demo\er-analysis-tools\extracted\msg\zhocn\item.msgbnd.dcx'; foreach($x in $b.Files|? Name -match 'WeaponName'){ foreach($e in ([SoulsFormats.FMG]::Read($x.Bytes)).Entries){ if($e.Text){ $names[$e.ID]=$e.Text } } }
$W=@(); $got=@{}; foreach($x in (Open-Param $r 'EquipParamWeapon').Rows){ $k=[int]$x['wepType'].Value; if($k -in 1,3,9,13,15,16,25,28,29,31 -and $x.ID -ge 1000000 -and $x.ID%10000 -eq 0 -and !$got[$k] -and $names[$x.ID]){ $got[$k]=1; $W+=$x } }
"weapons:"; foreach($x in $W){ "  {0} {1} type {2} variation {3} poise base {4} stamina dmg base {5}" -f $x.ID,$names[$x.ID],$x['wepType'].Value,$x['behaviorVariationId'].Value,$x['saWeaponDamage'].Value,$x['attackBaseStamina'].Value }
function Row($v,$j){ foreach($id in (100000000+$v*1000+$j),(100000000+[math]::Floor($v/100)*100000+$j),(100000000+$j)){ if($beh[[int]$id]){ return $beh[[int]$id] } } }
function Show($label,$j,$set){ $o=@(); foreach($x in $W|? { [int]$_['wepType'].Value -in $set }){ $bh=Row ([int]$x['behaviorVariationId'].Value) $j; if(!$bh){ $o+="$($names[$x.ID]) -"; continue }; $a=$atk[[int]$bh['refId'].Value]
    $o+="{0}: MV {1} 韧 {2} 耐伤 {3} 耗耐 {4}" -f $names[$x.ID],$a['atkPhysCorrection'].Value,$a['atkSuperArmorCorrection'].Value,$a['atkStamCorrection'].Value,$bh['stamina'].Value }; "$label judge $j | $($o -join ' | ')" }
foreach($j in 0,10,20,30,40,100,105,110,115,130){ Show 'R' $j (1,3,9,13,15,16) }
foreach($j in 0,10,100,105,110,115,125,180){ Show 'L' $j (25,28,29,31) }
foreach($id in 900959010,300000416,300000410,300000415){ $a=$atk[$id]; if($a){ "atk ${id}: MV phys {0} mag {1} fire {2} thun {3} ; flat phys {4} mag {5} ; 韧 corr {6} flat {7} ; 耐伤 corr {8} flat {9}" -f $a['atkPhysCorrection'].Value,$a['atkMagCorrection'].Value,$a['atkFireCorrection'].Value,$a['atkThunCorrection'].Value,$a['atkPhys'].Value,$a['atkMag'].Value,$a['atkSuperArmorCorrection'].Value,$a['atkSuperArmor'].Value,$a['atkStamCorrection'].Value,$a['atkStam'].Value } }
foreach($id in 300000410,300000415,300000416,700000624,700000604){ $x=$beh[$id]; if($x){ "beh ${id}: refType $($x['refType'].Value) ref $($x['refId'].Value) stamina $($x['stamina'].Value) mp $($x['mp'].Value)" } }

$raw=($r.Files|? Name -like '*\Bullet.param').Bytes; $n=[BitConverter]::ToUInt16($raw,10); $off=@{}; for($i=0;$i -lt $n;$i++){ $off[[BitConverter]::ToInt32($raw,64+24*$i)]=[BitConverter]::ToInt64($raw,64+24*$i+8) }
foreach($bid in 2060,2061,2062,2063){ $o=$off[$bid]; if($null -ne $o){ $aid=[BitConverter]::ToInt32($raw,$o); $a=$atk[$aid]; "bullet $bid atk ${aid}: MV phys $($a['atkPhysCorrection'].Value) flat phys $($a['atkPhys'].Value) mag $($a['atkMag'].Value) ; 韧 corr $($a['atkSuperArmorCorrection'].Value) flat $($a['atkSuperArmor'].Value) ; 耐伤 flat $($a['atkStam'].Value) ; next $([BitConverter]::ToInt32($raw,$o+172)) hitbullet $([BitConverter]::ToInt32($raw,$o+104))" } }
# straight swords: does every one have a row for each right-hand judge?
$bad=@(); $cnt=0; foreach($x in (Open-Param $r 'EquipParamWeapon').Rows){ if([int]$x['wepType'].Value -ne 3 -or $x.ID -lt 1000000){ continue }; $cnt++; foreach($j in 0,10,20,30,40,100,105,110,115,130){ if(!(Row ([int]$x['behaviorVariationId'].Value) $j)){ $bad+="$($x.ID):$j" } } }
"type 3 weapons $cnt without row: $(($bad|select -First 10) -join ' ')"
"types present: " + (((Open-Param $r 'EquipParamWeapon').Rows|? ID -ge 1000000|group { $_['wepType'].Value }|sort { [int]$_.Name }|% { "$($_.Name)=$($_.Count)" }) -join ' ')
