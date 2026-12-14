"""Adds the Isshin logic to the player script.  base\\script\\c0000.hks (game script + the left-hand skill mod) -> build\\action\\script\\c0000.hks"""
import os
H = os.path.dirname(os.path.abspath(__file__))
s = open(H + r'\base\script\c0000.hks', encoding='utf-8-sig', newline='').read(); nl = '\r\n' if '\r\n' in s else '\n'; s = s.replace('\r\n', '\n')
MARK = ' -- [IsshinDual]\n'
HOOKS = (
    # every full body event passes here
    ('function ExecEventAllBody(event)\n', 'function ExecEventAllBody(event)\n    event = IsshinDual_Replace(event)' + MARK),
    ('    LeftArts_Update() -- [LeftArts]\n', '    LeftArts_Update() -- [LeftArts]\n    IsshinDual_Update()' + MARK),
    ('function IsWeaponCanGuard()\n', 'function IsWeaponCanGuard()\n    if ISSHINDUAL_GUARD == 1 and IsshinDual_IsActive() == TRUE then' + MARK + '        return TRUE\n    end\n'),
    # which button was pressed, then which move follows
    ('    local request = GetAttackRequest(is_guard)\n\n    if request == ATTACK_REQUEST_INVALID then\n        return FALSE\n    end\n\n    act(DebugLogOutput, "ExecAttack request=" .. request)\n',
     '    local request = IsshinDual_Request(GetAttackRequest(is_guard))' + MARK + '\n    if request == ATTACK_REQUEST_INVALID then\n        return FALSE\n    end\n\n    act(DebugLogOutput, "ExecAttack request=" .. request)\n'),
    ('    -- 133 "[HKS] Switch Heavy to Heavy Sub"\n    -- Applied in TAE\n    if env(GetSpEffectID, 133) == TRUE then\n        if r2 == "W_AttackRightHeavy1Start" then\n',
     '    local isshin_event = IsshinDual_Choose(request)' + MARK + '''    if isshin_event ~= nil then
        IsshinDual_Fire(isshin_event)
        return TRUE
    elseif request == ISSHINDUAL_REQUEST_L2 then
        return FALSE
    end

''' + '    -- 133 "[HKS] Switch Heavy to Heavy Sub"\n    -- Applied in TAE\n    if env(GetSpEffectID, 133) == TRUE then\n        if r2 == "W_AttackRightHeavy1Start" then\n'),
    # the weapon's own stance skills give way to the L2 moves
    ('function ExecArtsStance(blend_type)\n', 'function ExecArtsStance(blend_type)\n    if IsshinDual_ArtsActive() == TRUE then' + MARK + '        return FALSE\n    end\n'),
    # tapping guard = deflect ; being hit inside the window
    ('    elseif is_guard_end == FALSE then\n        if env(ActionCancelRequest, ACTION_ARM_L1) == TRUE or env(ActionDuration, ACTION_ARM_L1) <= 0 then\n',
     '    elseif is_guard_end == FALSE then\n        if IsshinDual_Deflect() == TRUE then' + MARK + '            return TRUE\n        end\n        if env(ActionCancelRequest, ACTION_ARM_L1) == TRUE or env(ActionDuration, ACTION_ARM_L1) <= 0 then\n'),
    ('    local attack_dir = env(GetAtkDirection)\n    local damage_angle', '    IsshinDual_OnDamage()' + MARK + '    local attack_dir = env(GetAtkDirection)\n    local damage_angle'),
    # attacks from the air: in a jump, while falling, and the fall does not cut them off
    ('    -- Jump Fall\n    if env(GetSpEffectID, 145) == FALSE and GetVariable("JumpAttack_Land") == 0 then\n        hkbFireEvent("W_Jump_Loop")\n',
     '    local isshin_jump = IsshinDual_Jump()' + MARK + '''    if isshin_jump == 1 then
        return TRUE
    elseif isshin_jump == 2 then
        return FALSE
    end
''' + '    -- Jump Fall\n    if env(GetSpEffectID, 145) == FALSE and GetVariable("JumpAttack_Land") == 0 then\n        hkbFireEvent("W_Jump_Loop")\n'),
    ('        elseif ExecFallAttack() == TRUE then\n', '        elseif IsshinDual_AirAttack(0) == TRUE or ExecFallAttack() == TRUE then' + MARK),
    ('        return TRUE\n    end\n    if Act_Jump() == TRUE then\n        return\n    end\n\n    local equip_arm_no = 1\n', '        return TRUE\n    end\n    if Act_Jump() == TRUE then\n        return\n    end\n    if GetVariable("JumpAttackForm") == 0 and IsshinDual_AirAttack(0) == TRUE then' + MARK + '        return\n    end\n\n    local equip_arm_no = 1\n'),
    ('    if env(IsFalling) == FALSE then\n        return FALSE\n    end\n    if env(GetSpEffectID, 4070) == TRUE then\n', '    if env(IsFalling) == FALSE or IsshinDual_KeepFalling() == TRUE then' + MARK + '        return FALSE\n    end\n    if env(GetSpEffectID, 4070) == TRUE then\n'),
    ('    SetVariable("ToggleDash", 0)\n\n    act(FallPreventionAssist)\n    SetThrowAtkInvalid()\n    SetAIActionState()\n\n    if env(GetSpEffectID, 102050) == TRUE then\n        act(LockonFixedAngleCancel)\n    end\n\n    local bool = FALSE\n',
     '    SetVariable("ToggleDash", 0)\n\n    if g_IsshinDual_Air <= 0 then' + MARK + '        act(FallPreventionAssist)\n    end\n    SetThrowAtkInvalid()\n    SetAIActionState()\n\n    if env(GetSpEffectID, 102050) == TRUE then\n        act(LockonFixedAngleCancel)\n    end\n\n    local bool = FALSE\n'),
)
for old, new in HOOKS:
    assert s.count(old) == 1, old
    s = s.replace(old, new)
s = s.rstrip('\n') + '\n\n' + open(H + r'\src\isshin_dual.lua', encoding='utf-8').read()
open(H + r'\build\action\script\c0000.hks', 'w', encoding='utf-8-sig', newline='').write(s.replace('\n', nl))
