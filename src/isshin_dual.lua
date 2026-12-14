------------------------------------------
-- [IsshinDual] 一心双持 mod
--
-- 左右手各拿一把（不是双手握）时：
--   右手 直剑 / 曲剑 / 刀  +  左手 矛 / 大矛 / 戟 / 镰刀
--   →  R1 五连段、R2（点按 / 蓄力）、冲刺、翻滚、后撤、防御反击，以及站立和走路都用一心的动作
--   →  按住 L1 防御（原版是左手武器攻击），用左手长柄武器格挡；格挡后立刻按 R2 是防御反击
--   →  点一下 L1 弹刀：开头一小段是游戏自带的精准格挡（物理伤害全免），成功后按 R2 是强化过的防御反击
--   →  R2 点按是龙闪 / 雷枪，按住是樱舞真空斩 / 四连
--   →  跳跃 R1 空中前冲枪刺（刺完照常下落），跳跃 R2 雷枪（不耗专注值，给两把武器上雷附魔），
--      L2 真空斩（不耗专注值，可以用 ISSHINDUAL_ARTS_FP 设一个固定消耗；出招时减伤，命中回血）
--   →  停下脚步时不播原版的刹车动作，直接回到一心的站姿
-- 其它武器组合都和原版一样。
--
-- ===== 设置（改完保存，重启游戏生效）=====
------------------------------------------
-- 总开关：1 开，0 关
ISSHINDUAL_ENABLE = 1

-- 站立、走路、冲刺、防御也用一心的姿势：1 开，0 关（关掉后只换攻击动作）
ISSHINDUAL_STANCE = 1

-- L1 用来防御和弹刀：1 开，0 关（关掉后 L1 恢复成左手武器攻击）
ISSHINDUAL_GUARD = 1

-- 跳跃 R1 前冲枪刺、跳跃 R2 雷枪：1 开，0 关（关掉后恢复成原版跳跃攻击）
ISSHINDUAL_AIR = 1

-- L2 放真空斩：1 开，0 关（关掉后 L2 恢复成武器自己的战技）
ISSHINDUAL_ARTS = 1

-- L2 真空斩消耗多少专注值（0 到 63 的整数，0 = 不消耗）；设了数值后，不够时放不出来
ISSHINDUAL_ARTS_FP = 0

-- 按下 L1 到松开不超过这么多秒算“点一下”（弹刀），超过算普通防御
ISSHINDUAL_TAP = 0.3

-- R2 按住超过这么多秒算“按住”
ISSHINDUAL_HOLD = 0.3

-- 起跳后至少过这么多秒才出空中招式（按早了会等到这时自动放）
ISSHINDUAL_AIR_DELAY = 0.2
------------------------------------------

-- 原版事件 → 一心事件
g_IsshinDual_Map = {
    W_AttackRightLight1 = "W_AttackIsshinLight1",
    W_AttackRightLight2 = "W_AttackIsshinLight2",
    W_AttackRightLight3 = "W_AttackIsshinLight3",
    W_AttackRightLight4 = "W_AttackIsshinLight4",
    W_AttackRightLight5 = "W_AttackIsshinLight5",
    W_AttackRightLight6 = "W_AttackIsshinLight1",
    W_AttackRightLightSubStart = "W_AttackIsshinLight2",
    W_AttackRightLightDash = "W_AttackIsshinLightDash",
    W_AttackRightHeavyDash = "W_AttackIsshinHeavyDash",
    W_AttackRightLightStep = "W_AttackIsshinLightStep",
    W_AttackRightLightStealth = "W_AttackIsshinLightStep",
    W_AttackRightBackstep = "W_AttackIsshinBackstep",
    W_AttackRightHeavy1SubStart = "W_AttackIsshinHeavy1Start",
    W_AttackRightHeavy1Start = "W_AttackIsshinHeavy1Start",
    W_AttackRightHeavy1End = "W_AttackIsshinHeavy1End",
    W_AttackRightHeavy2Start = "W_AttackIsshinHeavy2Start",
    W_AttackRightHeavy2End = "W_AttackIsshinHeavy2End",
    W_AttackRightHeavySpecial1SubStart = "W_AttackIsshinHeavySpecial1Start",
    W_AttackRightHeavySpecial1Start = "W_AttackIsshinHeavySpecial1Start",
    W_AttackRightHeavySpecial1End = "W_AttackIsshinHeavySpecial1End",
    W_AttackRightHeavySpecial2Start = "W_AttackIsshinHeavySpecial2Start",
    W_AttackRightHeavySpecial2End = "W_AttackIsshinHeavySpecial2End",
    W_AttackRightHeavyCounter = "W_AttackIsshinHeavyCounter"
}

g_IsshinDual_Stance = 0 -- 现在图里的值
g_IsshinDual_Wait = 0   -- 新值已经稳定了多少秒

function IsshinDual_IsActive()
    if ISSHINDUAL_ENABLE ~= 1 or c_Style ~= HAND_RIGHT or env(IsCOMPlayer) == TRUE then
        return FALSE
    end
    if GetEquipType(HAND_RIGHT, WEAPON_CATEGORY_STRAIGHT_SWORD, WEAPON_CATEGORY_CURVEDSWORD, WEAPON_CATEGORY_KATANA,
            WEAPON_CATEGORY_RAPIER, WEAPON_CATEGORY_LARGE_RAPIER, WEAPON_CATEGORY_SHORT_SWORD) == FALSE then
        return FALSE
    end
    return GetEquipType(HAND_LEFT, WEAPON_CATEGORY_SPEAR, WEAPON_CATEGORY_LARGE_SPEAR, WEAPON_CATEGORY_HALBERD,
        WEAPON_CATEGORY_LARGE_SCYTHE)
end

ISSHINDUAL_REQUEST_L2 = "IsshinL2"
g_IsshinDual_Held = 0        -- L1 这次按住了多少秒
g_IsshinDual_HeldLast = 0    -- 上一帧 L1 是否按着
g_IsshinDual_Guarding = 0    -- 这一帧在防御动作里
g_IsshinDual_Side = 0        -- 弹刀左右交替
g_IsshinDual_Success = 0     -- 弹刀成功后的剩余秒数，期间 R2 = 防御反击
g_IsshinDual_Jumping = 0     -- 这一帧在跳跃动作里
g_IsshinDual_JumpTime = 0    -- 起跳后的秒数
g_IsshinDual_AirMove = ""   -- 跳跃中按下、等着放的招式
g_IsshinDual_Thrust = -1     -- 空中枪刺已经过了多少秒，-1 = 没在刺
g_IsshinDual_ThrustUsed = 0  -- 这次腾空已经刺过
g_IsshinDual_Ground = 0      -- 离开空中动作多少秒了
g_IsshinDual_Air = 0         -- 空中招式开始后，这么多秒内下落不打断它
g_IsshinDual_MoveTime = 0    -- 上一个全身动作开始后过了多少秒

-- 跑步、冲刺停下时原版会先播一段刹车动作（原版的持武器姿势），看起来像先回了默认站姿。站姿换成一心时跳过它
-- 0 = 照常进入刹车状态（它的画面在行为图里已经换成一心待机）；1 = 跳过刹车状态直接回待机（试过：之后再移动上半身会抖）
ISSHINDUAL_SKIP_STOP = 0
g_IsshinDual_Stop = {
    W_RunStopFront = 1,
    W_RunStopBack = 1,
    W_RunStopLeft = 1,
    W_RunStopRight = 1,
    W_DashStop = 1
}

-- 在 ExecEventAllBody 里调用：所有全身动作事件都经过这里
function IsshinDual_Replace(event)
    local new_event = g_IsshinDual_Map[event]

    g_IsshinDual_Air = 0
    g_IsshinDual_Thrust = -1
    g_IsshinDual_MoveTime = 0
    if new_event ~= nil and IsshinDual_IsActive() == TRUE then
        return new_event
    end
    if ISSHINDUAL_SKIP_STOP == 1 and g_IsshinDual_Stop[event] ~= nil and g_IsshinDual_Stance == 1 then
        return "W_Idle"
    end
    return event
end

-- 放出一招，收尾和原版 ExecAttack 相同
function IsshinDual_Fire(event)
    ExecEventAllBody(event)
    SetInterruptType(INTERRUPT_FINDATTACK)
    SetAttackHand(HAND_RIGHT)
    SetGuardHand(HAND_LEFT)
    act(SetNpcAIAttackRequestIDAfterBlend, env(GetNpcAIAttackRequestID))
    SetAIActionState()
end

------------------------------------------
-- L2 真空斩
------------------------------------------
function IsshinDual_ArtsActive()
    if ISSHINDUAL_ARTS == 1 and IsshinDual_IsActive() == TRUE then
        return TRUE
    end
    return FALSE
end

-- 在 ExecAttack 里调用：单独按 L2 才接管；互动键（左手战技 mod 的修饰键）按着时不接管
function IsshinDual_Request(request)
    if env(ActionRequest, ACTION_ARM_L2) == FALSE or IsshinDual_ArtsActive() == FALSE then
        return request
    end
    if env(ActionRequest, ACTION_ARM_R1) == TRUE or env(ActionRequest, ACTION_ARM_R2) == TRUE then
        return request
    end
    if env(ActionDuration, ACTION_ARM_ACTION) > 0 or LeftArts_ModifierHeld() == 1 then
        return ATTACK_REQUEST_INVALID
    end
    return ISSHINDUAL_REQUEST_L2
end

-- 扣专注值。武器自带战技的消耗各不相同（居合这类架势是 0），所以不用它，改成固定值：
-- 参数表里加了 6 行状态效果，分别扣 1、2、4、8、16、32 点，按需要的数目组合
ISSHINDUAL_FP_ROW = 9005901

function IsshinDual_TakeFP(points)
    local row = ISSHINDUAL_FP_ROW
    local left = math.floor(points)

    while left > 0 and row < ISSHINDUAL_FP_ROW + 6 do
        if left % 2 == 1 then
            act(AddSpEffect, row)
        end
        left = math.floor(left / 2)
        row = row + 1
    end
end

-- 在 ExecAttack 里调用：返回 nil = 交给原来的流程
function IsshinDual_Choose(request)
    if request == ISSHINDUAL_REQUEST_L2 and env(GetFP) >= ISSHINDUAL_ARTS_FP then
        IsshinDual_TakeFP(ISSHINDUAL_ARTS_FP)
        return "W_AttackIsshinSweep"
    end
    if request == ATTACK_REQUEST_RIGHT_HEAVY and g_IsshinDual_Success > 0 and IsshinDual_IsActive() == TRUE then
        g_IsshinDual_Success = 0
        return "W_AttackIsshinHeavyCounter"
    end
    return nil
end

------------------------------------------
-- L1 弹刀
------------------------------------------
-- 防御动作里每帧调用：按下后很快松开 → 弹刀
function IsshinDual_Deflect()
    if ISSHINDUAL_GUARD ~= 1 or IsshinDual_IsActive() == FALSE then
        return FALSE
    end
    g_IsshinDual_Guarding = 1
    if env(ActionDuration, ACTION_ARM_L1) > 0 or g_IsshinDual_Held > ISSHINDUAL_TAP or c_IsStealth == TRUE then
        return FALSE
    end
    g_IsshinDual_Side = 1 - g_IsshinDual_Side
    if g_IsshinDual_Side == 1 then
        ExecEventAllBody("W_AttackIsshinDeflectR")
    else
        ExecEventAllBody("W_AttackIsshinDeflectL")
    end
    SetGuardHand(HAND_LEFT)
    return TRUE
end

-- 受击时调用。9000050 = 弹刀动作的格挡段，102001 = 其中的精准格挡段（都写在动作数据里）
function IsshinDual_OnDamage()
    if env(GetReceivedDamageType) ~= DAMAGE_TYPE_GUARD or env(GetSpEffectID, 9000050) == FALSE
        or IsshinDual_IsActive() == FALSE then
        return
    end
    act(AddSpEffect, 9000051) -- 火花和金属声
    if env(GetSpEffectID, 102001) == TRUE then
        SetJustGuardSucceedEffect(2) -- 游戏自带：5 秒内防御反击的伤害和削韧提高，连续成功逐级增加
        g_IsshinDual_Success = 1.2
    end
end

------------------------------------------
-- 跳跃 R1 / R2
------------------------------------------
-- 跳跃和下落动作里每帧调用。返回 TRUE = 已经放出
function IsshinDual_AirAttack(delay)
    if ISSHINDUAL_AIR ~= 1 or IsshinDual_IsActive() == FALSE then
        return FALSE
    end
    g_IsshinDual_Ground = 0
    if env(ActionRequest, ACTION_ARM_R1) == TRUE then
        if g_IsshinDual_ThrustUsed == 1 then
            ResetRequest() -- 一次腾空只能刺一下，不然能一直飞；还可以接 R2 雷枪
            return TRUE
        end
        g_IsshinDual_AirMove = "W_AttackIsshinThrust"
    elseif env(ActionRequest, ACTION_ARM_R2) == TRUE then
        g_IsshinDual_AirMove = "W_AttackIsshinThunder"
    end
    if g_IsshinDual_AirMove == "" or g_IsshinDual_JumpTime < delay then
        return FALSE
    end
    local thrust = g_IsshinDual_AirMove == "W_AttackIsshinThrust"

    IsshinDual_Fire(g_IsshinDual_AirMove)
    g_IsshinDual_AirMove = ""
    g_IsshinDual_Air = 1.5
    if thrust == true then
        g_IsshinDual_Thrust = 0
        g_IsshinDual_ThrustUsed = 1
    end
    return TRUE
end

-- 在 JumpCommonFunction 里调用。返回 1 = 已经放出，2 = 已按下但还要等，0 = 没有
function IsshinDual_Jump()
    g_IsshinDual_Jumping = 1
    if GetVariable("JumpAttackForm") ~= 0 or GetVariable("JumpAttack_Land") ~= 0 then
        return 0
    end
    if IsshinDual_AirAttack(ISSHINDUAL_AIR_DELAY) == TRUE then
        return 1
    end
    if g_IsshinDual_AirMove ~= "" then
        return 2
    end
    return 0
end

-- 在 ExecFallStart 里调用：空中招式刚开始、落差不大时，下落不打断它
function IsshinDual_KeepFalling()
    if g_IsshinDual_Thrust >= 0 and g_IsshinDual_Thrust < ISSHINDUAL_THRUST_TIME + 0.1 then
        return TRUE -- 枪刺时悬空，由 AttackIsshinThrust_onUpdate 决定什么时候继续下落
    end
    if g_IsshinDual_Air > 0 and env(GetFallHeight) / 100 < 5 then
        return TRUE
    end
    return FALSE
end

-- 枪刺动作里不受重力的时间，和 moves.json 的 hover 一致
ISSHINDUAL_THRUST_TIME = 0.6

-- 刺完还在空中就回到普通下落，已经落地就把动作收完
function AttackIsshinThrust_onUpdate()
    if g_IsshinDual_Thrust >= ISSHINDUAL_THRUST_TIME and env(IsFalling) == TRUE then
        g_IsshinDual_Thrust = -1
        g_IsshinDual_Air = 0
        hkbFireEvent("W_Jump_Loop")
        return
    end
    if g_IsshinDual_Thrust >= ISSHINDUAL_THRUST_TIME + 0.25 then
        g_IsshinDual_Thrust = -1 -- 在地上
        g_IsshinDual_Air = 0
    end
    IsshinDual_Extra()
end

function IsshinDual_Timers()
    local dt = GetDeltaTime()

    if env(ActionDuration, ACTION_ARM_L1) > 0 then
        if g_IsshinDual_HeldLast == 0 then
            g_IsshinDual_Held = 0
        end
        g_IsshinDual_Held = g_IsshinDual_Held + dt
        g_IsshinDual_HeldLast = 1
    else
        if g_IsshinDual_Guarding == 0 then
            g_IsshinDual_Held = 0
        end
        g_IsshinDual_HeldLast = 0
    end
    g_IsshinDual_Guarding = 0
    g_IsshinDual_Success = math.max(0, g_IsshinDual_Success - dt)
    g_IsshinDual_Air = math.max(0, g_IsshinDual_Air - dt)
    g_IsshinDual_MoveTime = g_IsshinDual_MoveTime + dt
    if g_IsshinDual_Jumping == 1 then
        g_IsshinDual_JumpTime = g_IsshinDual_JumpTime + dt
    else
        g_IsshinDual_JumpTime = 0
        g_IsshinDual_AirMove = ""
    end
    g_IsshinDual_Jumping = 0
    if g_IsshinDual_Thrust >= 0 then
        g_IsshinDual_Thrust = g_IsshinDual_Thrust + dt
        if g_IsshinDual_Thrust > 1.5 then
            g_IsshinDual_Thrust = -1
        end
    else
        g_IsshinDual_Ground = g_IsshinDual_Ground + dt
        if g_IsshinDual_Ground > 0.15 and env(IsFalling) == FALSE then
            g_IsshinDual_ThrustUsed = 0
        end
    end
end

-- 每帧调用：武器组合稳定 0.2 秒后才切换站姿，避免换武器途中来回跳
function IsshinDual_Update()
    local want = 0

    IsshinDual_Timers()
    if ISSHINDUAL_STANCE == 1 and env(IsOnMount) ~= TRUE and IsshinDual_IsActive() == TRUE then
        want = 1
    end
    if want == g_IsshinDual_Stance then
        g_IsshinDual_Wait = 0
        return
    end
    g_IsshinDual_Wait = g_IsshinDual_Wait + GetDeltaTime()
    if g_IsshinDual_Wait >= 0.2 then
        g_IsshinDual_Stance = want
        g_IsshinDual_Wait = 0
        SetVariable("IsshinStance", want)
    end
end

-- 五连段不受武器原本段数限制，第五段之后回到第一段
function IsshinDual_Light(next_r1, count)
    if g_ComboReset == TRUE then
        next_r1 = "W_AttackRightLight1"
    end
    AttackCommonFunction(next_r1, "W_AttackRightHeavy1Start", "W_AttackLeftLight1", "W_AttackLeftHeavy1",
        "W_AttackBothLight1", "W_AttackBothHeavy1Start", FALSE, TRUE, count)
end

function AttackIsshinLight1_onUpdate()
    IsshinDual_Light("W_AttackRightLight2", 1)
end

function AttackIsshinLight2_onUpdate()
    IsshinDual_Light("W_AttackRightLight3", 2)
end

function AttackIsshinLight3_onUpdate()
    IsshinDual_Light("W_AttackRightLight4", 3)
end

function AttackIsshinLight4_onUpdate()
    IsshinDual_Light("W_AttackRightLight5", 4)
end

-- 第五段的动作在这之后是转身小跑回来（只狼里一心冲过头再折返），这里在转身前收招
ISSHINDUAL_LIGHT5_END = 1.5

function AttackIsshinLight5_onUpdate()
    if g_IsshinDual_MoveTime >= ISSHINDUAL_LIGHT5_END then
        ExecEventAllBody("W_Idle")
        return
    end
    IsshinDual_Light("W_AttackRightLight1", 0)
end

-- 其余招式的衔接和原版右手攻击完全相同
function AttackIsshinLightDash_onUpdate()
    AttackRightLightDash_onUpdate()
end

function AttackIsshinHeavyDash_onUpdate()
    AttackRightHeavyDash_onUpdate()
end

function AttackIsshinLightStep_onUpdate()
    AttackRightLightStep_onUpdate()
end

function AttackIsshinBackstep_onUpdate()
    AttackRightBackstep_onUpdate()
end

-- R2 起手：松得早就把这一招打完（点按），一直按着就换成另一招（原版相反，是松手才换）
function IsshinDual_Hold(event)
    if env(GetSpEffectID, 100280) == TRUE and env(ActionDuration, ACTION_ARM_R2) >= ISSHINDUAL_HOLD * 1000 then
        ExecEventAllBody(event)
    end
end

function AttackIsshinHeavy1Start_onUpdate()
    local r1 = "W_AttackRightLightSubStart"

    if g_ComboReset == TRUE then
        r1 = "W_AttackRightLight1"
    end
    if AttackCommonFunction(r1, "W_AttackRightHeavy2Start", "W_AttackLeftLight1", "W_AttackLeftHeavy1",
        "W_AttackBothLight1", "W_AttackBothHeavy1Start", FALSE, TRUE, 1) == TRUE then
        return
    end
    IsshinDual_Hold("W_AttackRightHeavy1End")
end

function AttackIsshinHeavy1End_onUpdate()
    AttackRightHeavy1End_onUpdate()
end

function AttackIsshinHeavy2Start_onUpdate()
    if AttackCommonFunction("W_AttackRightLight1", "W_AttackRightHeavy1Start", "W_AttackLeftLight1",
        "W_AttackLeftHeavy1", "W_AttackBothLight1", "W_AttackBothHeavy1Start", FALSE, TRUE, 0) == TRUE then
        return
    end
    IsshinDual_Hold("W_AttackRightHeavy2End")
end

function AttackIsshinHeavy2End_onUpdate()
    AttackRightHeavy2End_onUpdate()
end

function AttackIsshinHeavySpecial1Start_onUpdate()
    AttackRightHeavySpecial1Start_onUpdate()
end

function AttackIsshinHeavySpecial1End_onUpdate()
    AttackRightHeavySpecial1End_onUpdate()
end

function AttackIsshinHeavySpecial2Start_onUpdate()
    AttackRightHeavySpecial2Start_onUpdate()
end

function AttackIsshinHeavySpecial2End_onUpdate()
    AttackRightHeavySpecial2End_onUpdate()
end

function AttackIsshinHeavyCounter_onUpdate()
    AttackRightHeavyCounter_onUpdate()
end

-- 新加的招式：打完 R1 回到第一段，R2 照常
function IsshinDual_Extra()
    AttackCommonFunction("W_AttackRightLight1", "W_AttackRightHeavy1Start", "W_AttackLeftLight1", "W_AttackLeftHeavy1",
        "W_AttackBothLight1", "W_AttackBothHeavy1Start", FALSE, TRUE, 1)
end

function AttackIsshinThunder_onUpdate()
    IsshinDual_Extra()
end

function AttackIsshinSweep_onUpdate()
    IsshinDual_Extra()
end

function AttackIsshinDeflectR_onUpdate()
    IsshinDual_Extra()
end

function AttackIsshinDeflectL_onUpdate()
    IsshinDual_Extra()
end
