if incompatibilityCond then return 0 end

-- ** DROPPED STAR OBJECT ** --

local function bhv_kirby_drop_star_init(o)
    o.oVelY = 20
    
    obj_set_billboard(o)
    cur_obj_scale(0.4)
    smlua_anim_util_set_animation(o, "ANIM_KIRBY_STAR_LOOP")
    
    network_init_object(o, true, nil)
end

local END_JUMP_TIMER = 60
local function bhv_kirby_drop_star_loop(o)
    if o.oTimer < END_JUMP_TIMER then o.oVelY = o.oVelY - 4 end
    o.header.gfx.pos.y = o.header.gfx.pos.y + o.oVelY
    if o.header.gfx.pos.y < o.oPosY then
       o.oVelY = 20 * (math.max(END_JUMP_TIMER - o.oTimer, 0) / END_JUMP_TIMER)
    end

    o.header.gfx.scale.x = approach_f32(o.header.gfx.scale.x, 0.625, 0.125, 0.125)
    o.header.gfx.scale.y = approach_f32(o.header.gfx.scale.y, 0.625, 0.125, 0.125)
    o.header.gfx.scale.z = approach_f32(o.header.gfx.scale.z, 0.625, 0.125, 0.125)

    if o.oTimer > 75 then obj_flicker_and_disappear(o, 75) end
end

id_bhvKirbyDropStar_JJJ = hook_behavior(nil, OBJ_LIST_LEVEL, false, bhv_kirby_drop_star_init, bhv_kirby_drop_star_loop, "bhvKirbyDropStar_JJJ")

-- ** ACTUAL LOGIC ** --

local function is_local_or_kirby(o)
    local m = nearest_mario_state_to_object(o)
    local currChar = charSelect.character_get_current_number(m.playerIndex)
    return m.playerIndex == 0 and (currChar == kirbyCharID or currChar == dededeCharID) and not is_moveset_off()
end

_G.kirbyDeluxe.spawn_drop_star = function (x, y, z, amount, radius, yaw)
    play_sound(SOUND_GENERAL_COIN_SPURT, gGlobalSoundSource)
    local amount = amount or 1
    local radius = radius or 0
    local yaw = yaw or 0
    local piePiece = 35536 * 2 / amount
    for i = 1, amount do
        local anglePiece = (piePiece * i) + yaw
        spawn_sync_object(id_bhvKirbyDropStar_JJJ, E_MODEL_KIRBY_STAR, x + (sins(anglePiece) * radius), y, z + (coss(anglePiece) * radius), nil)
    end
end

define_custom_obj_fields({
    oKirbySubhealth = 's32', -- Boss Subhealth 
    oKirbyInvicFrames = 's32', -- Invincibility frames, prevents quick attacks
    oKirbyStarSpawnTimer = 's32', -- Timer for when a boss should spawn dropped stars, if applicable.
})

-- Table that contains every Mario action that can hurt a boss.
local allowedMarioActions = {
    {id = ACT_KIRBY_GHOST_DASH}, 
    {id = ACT_GROUND_POUND,    cond = function (m) local idx = m.playerIndex; local p = gPlayerSyncTable[idx]; return m.prevAction == ACT_FLYING and p.kirbyIsAbilityAction end}, 
    {id = ACT_BUTT_SLIDE_AIR,  cond = function (m) local idx = m.playerIndex; local p = gPlayerSyncTable[idx]; return p.kirbyIsAbilityAction end}, 
    {id = ACT_BUTT_SLIDE,      cond = function (m) local idx = m.playerIndex; local p = gPlayerSyncTable[idx]; return p.kirbyIsAbilityAction end}, 
    {id = ACT_BUTT_SLIDE_STOP, cond = function (m) local idx = m.playerIndex; local p = gPlayerSyncTable[idx]; return p.kirbyIsAbilityAction end}, 
    {id = ACT_FLYING}, {id = ACT_DEDEDE_JUMP}, {id = ACT_DEDEDE_DIVE_SLIDE}, {id = ACT_DIVE}
}
_G.kirbyDeluxe.add_mario_attack_action = function (id, cond)
    return table.insert(allowedMarioActions, {id = id, cond = cond})
end

-- Table that contains every object that can hurt a boss.
local bossHurtID = {
    {id = id_bhvMario, cond = function (o)
        local m = get_mario_state_from_object(o)
        for i = 1, #allowedMarioActions do
            local currAction = allowedMarioActions[i]
            if m.action == currAction.id and (currAction.cond == nil or run_func_or_get_var(currAction.cond, m)) then
                return true
            end
        end
        return false
    end, hitPoints = 2, canDelete = false}, 
    {id = id_bhvKirbyStar_JJJ,              cond = true,                                      hitPoints = function(o) return 3 * o.oBehParams end, canDelete = function(o) return o.oBehParams == 1 end}, 
    {id = id_bhvTreeLeaf,                   cond = function (o) return o.oBehParams == 1 end, hitPoints = 1,                                       canDelete = true}, 
    {id = id_bhvDededeHammer_JJJ,           cond = true,                                      hitPoints = 4,                                       canDelete = false}, 
    {id = id_bhvDededeShockwave_JJJ,        cond = true,                                      hitPoints = 3,                                       canDelete = false}, 
    {id = id_bhvDededeBouncingFireball_JJJ, cond = function (o) return o.oBehParams ~= 0 end, hitPoints = 2,                                       canDelete = false}, 
}
_G.kirbyDeluxe.add_boss_attack_object = function (id, cond, hitPoints, canDelete)
    return table.insert(bossHurtID, {id = id, cond = cond, hitPoints = hitPoints, canDelete = canDelete})
end

_G.kirbyDeluxe.spawn_drop_star_timer = function (o, timeToReset, x, y, z, amount, radius, yaw)
    if not is_local_or_kirby(o) then return end

    o.oKirbyStarSpawnTimer = o.oKirbyStarSpawnTimer - 1
    if o.oKirbyStarSpawnTimer == 0 then
        kirbyDeluxe.spawn_drop_star(x, y, z, amount, radius, yaw)
        o.oKirbyStarSpawnTimer = timeToReset
    end
end

_G.kirbyDeluxe.init_boss_subhealth_system = function (o, health, starSpawnTimer)
    o.oKirbySubhealth = health or 0
    o.oKirbyInvicFrames = 0
    o.oKirbyStarSpawnTimer = starSpawnTimer or 0
    network_init_object(o, true, {"oKirbySubhealth", "oKirbyInvicFrames", "oKirbyStarSpawnTimer"})
end

_G.kirbyDeluxe.update_boss_subhealth_system = function (o, radius, fullInvicFrames, fullHealth, hurtFunction, allowHurtFunction, playDefeatSound)
    if not is_local_or_kirby(o) then return end

    if o.oKirbyInvicFrames > 0 then
        if o.oKirbyInvicFrames % 2 == 0 then
            o.header.gfx.node.flags = o.header.gfx.node.flags & ~GRAPH_RENDER_ACTIVE
        else
            o.header.gfx.node.flags = o.header.gfx.node.flags | GRAPH_RENDER_ACTIVE
        end
        o.oKirbyInvicFrames = o.oKirbyInvicFrames - 1
        if o.oKirbyInvicFrames <= 0 and (o.header.gfx.node.flags & GRAPH_RENDER_ACTIVE) == 0 then
            o.header.gfx.node.flags = o.header.gfx.node.flags | GRAPH_RENDER_ACTIVE
        end
    else
        for i = 1, #bossHurtID do
            local currID = bossHurtID[i]
            local oOther = obj_get_first_with_behavior_id(currID.id)
            while oOther do
                local dist = dist_between_objects(o, oOther)
                if dist <= radius and run_func_or_get_var(currID.cond, oOther, o) then
                    if allowHurtFunction == nil or allowHurtFunction(o) then
                        local hitPoints = run_func_or_get_var(currID.hitPoints, oOther)
                        local isDefeated = (o.oKirbySubhealth - hitPoints) <= 0 and o.oHealth == 1 and (playDefeatSound == nil or playDefeatSound)
                        play_kirby_sound(isDefeated and KIRBY_SOUND_BOSS_DEFEAT or KIRBY_SOUND_BOSS_HIT, o.header.gfx.pos, isDefeated and 2 or 1.25)
                        for i = 1, (isDefeated and 10 or hitPoints) do
                            spawn_non_sync_object(id_bhvBreakBoxTriangle, E_MODEL_CARTOON_STAR, oOther.oPosX, oOther.oPosY, oOther.oPosZ, function (o) 
                                o.oAnimState = 3
                                o.oPosY = o.oPosY + 50
                                o.oMoveAngleYaw = random_u16()
                                o.oFaceAngleYaw = o.oMoveAngleYaw
                                o.oFaceAnglePitch = random_u16()
                                o.oVelY = random_f32_around_zero(20)
                                o.oAngleVelPitch = 0x80 * (random_float() + 50)
                                o.oForwardVel = isDefeated and 40 or 20
                                obj_scale(o, isDefeated and 0.375 or 0.25)
                            end)
                        end
                        spawn_non_sync_object(id_bhvSparkle, E_MODEL_SPARKLES_ANIMATION, oOther.oPosX, oOther.oPosY, oOther.oPosZ, function (o) obj_scale(o, o.oHealth == 1 and 8 or math.clamp(hitPoints, 1, 4)) end)
                        cur_obj_shake_screen((hitPoints > 3 and SHAKE_POS_LARGE) or ((hitPoints <= 3 and hitPoints > 1) and SHAKE_POS_MEDIUM) or SHAKE_POS_SMALL)
                        o.oKirbySubhealth = o.oKirbySubhealth - hitPoints
                        o.oKirbyInvicFrames = fullInvicFrames
                    end
                    -- Not having the "id_bhvMario" check causes a crash, oddly enough this being the first crash i've ever experienced in SM64CoopDX!
                    --if currID.id ~= id_bhvMario and (currID.canDelete == nil or run_func_or_get_var(currID.canDelete, oOther, o)) then
                    if currID.canDelete == nil or run_func_or_get_var(currID.canDelete, oOther, o) then
                        obj_mark_for_deletion(oOther)
                    end
                    break
                end
                oOther = obj_get_next_with_same_behavior_id(oOther)
            end
        end
    end

    if o.oKirbySubhealth <= 0 then
        hurtFunction(o)
        o.oKirbySubhealth = fullHealth
    end
end

-- ** HOOKING OBJECT BEHAVIORS ** --

-- King Bob-omb
local BOBOMB_INVINC_FRAMES =   10
local BOBOMB_FULL_HEALTH =     9
local BOBOMB_DROP_STAR_TIMER = 200
local BOBOMB_RADIUS =          200
id_bhvKingBobomb = hook_behavior(id_bhvKingBobomb, OBJ_LIST_GENACTOR, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, BOBOMB_FULL_HEALTH, 20)
end, function (o)
    if o.oIntangibleTimer < 0 then
        if (o.oAction == 0 and o.oSubAction == 0) or o.oAction == 4 then o.oKirbySubhealth = BOBOMB_FULL_HEALTH end
        if o.oAction == 3 then o.oKirbyInvicFrames = 0 end
        return
    end
    kirbyDeluxe.spawn_drop_star_timer(o, BOBOMB_DROP_STAR_TIMER, o.oPosX, o.oPosY, o.oPosZ, 3, 300, o.oMoveAngleYaw)
    kirbyDeluxe.update_boss_subhealth_system(o, BOBOMB_RADIUS, BOBOMB_INVINC_FRAMES, BOBOMB_FULL_HEALTH, function (o)
        for i = 0, MAX_PLAYERS - 1 do
            local m = gMarioStates[i]
            --if is_player_active(m) ~= 0 and dist_between_objects(o, m.marioObj) < 500 and m.action == ACT_GRABBED then
            if m.heldByObj == o then
                m.heldByObj = nil
                set_mario_action(m, ACT_FREEFALL, 0)
                break
            end
        end
        cur_obj_play_sound_2(SOUND_OBJ_KING_BOBOMB_JUMP)
        cur_obj_init_animation_with_sound(2)
        o.oHeldState = HELD_THROWN
        o.oAction = 4
    end)
end, "bhvKingBobomb")

-- Chain Chomp
local CCHOMP_INVINC_FRAMES = 10
local CCHOMP_FULL_HEALTH = 6
local CCHOMP_RADIUS = 400
id_bhvChainChomp = hook_behavior(id_bhvChainChomp, OBJ_LIST_GENACTOR, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, CCHOMP_FULL_HEALTH, 0)
end, function (o)
    if o.oChainChompReleaseStatus ~= CHAIN_CHOMP_NOT_RELEASED then return end
    kirbyDeluxe.update_boss_subhealth_system(o, CCHOMP_RADIUS, CCHOMP_INVINC_FRAMES, CCHOMP_FULL_HEALTH, function (o)
        o.oSubAction = CHAIN_CHOMP_SUB_ACT_LUNGE
        o.oChainChompMaxDistFromPivotPerChainPart = 900 / 5
        o.oForwardVel = 0
        o.oVelY = 300
        o.oGravity = -4
        o.oChainChompTargetPitch = -0x3000
    end, nil, false)
end, "bhvChainChomp")

-- Big Bully (+ Chill Bully)
local BBULLY_RADIUS =          200
local BBULLY_DROP_STAR_TIMER = 60
id_bhvBigBully = hook_behavior(id_bhvBigBully, OBJ_LIST_GENACTOR, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, 0, BBULLY_DROP_STAR_TIMER / 2)
end, function (o)
    if o.oAction == BULLY_ACT_CHASE_MARIO then
        local angle = o.oMoveAngleYaw + degrees_to_sm64(180)
        kirbyDeluxe.spawn_drop_star_timer(o, BBULLY_DROP_STAR_TIMER, o.oPosX + sins(angle) * BBULLY_RADIUS, o.oPosY, o.oPosZ + coss(angle) * BBULLY_RADIUS)
    end
end, "bhvBigBully")

id_bhvBigBullyWithMinions = hook_behavior(id_bhvBigBullyWithMinions, OBJ_LIST_GENACTOR, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, 0, BBULLY_DROP_STAR_TIMER / 2)
end, function (o)
    if o.oAction == BULLY_ACT_CHASE_MARIO then
        local angle = o.oMoveAngleYaw + degrees_to_sm64(180)
        kirbyDeluxe.spawn_drop_star_timer(o, BBULLY_DROP_STAR_TIMER, o.oPosX + sins(angle) * BBULLY_RADIUS, o.oPosY, o.oPosZ + coss(angle) * BBULLY_RADIUS)
    end
end, "bhvBigBullyWithMinions")

id_bhvBigChillBully = hook_behavior(id_bhvBigChillBully, OBJ_LIST_GENACTOR, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, 0, BBULLY_DROP_STAR_TIMER / 2)
end, function (o)
    if o.oAction == BULLY_ACT_CHASE_MARIO then
        local angle = o.oMoveAngleYaw + degrees_to_sm64(180)
        kirbyDeluxe.spawn_drop_star_timer(o, BBULLY_DROP_STAR_TIMER, o.oPosX + sins(angle) * BBULLY_RADIUS, o.oPosY, o.oPosZ + coss(angle) * BBULLY_RADIUS)
    end
end, "bhvBigChillBully")

-- Big Boo
id_bhvBalconyBigBoo = hook_behavior(id_bhvBalconyBigBoo, OBJ_LIST_GENACTOR, false, nil, function (o)
    if not is_local_or_kirby(o) then return end
    local m = nearest_mario_state_to_object(o)
    if dist_between_objects(m.marioObj, o) < 1500 and o.oBooTargetOpacity == 255 and o.oOpacity == 60 then
        kirbyDeluxe.spawn_drop_star(o.oPosX, o.oPosY, o.oPosZ)
    end
end, "bhvBalconyBigBoo")

id_bhvMerryGoRoundBigBoo = hook_behavior(id_bhvMerryGoRoundBigBoo, OBJ_LIST_GENACTOR, false, nil, function (o)
    if not is_local_or_kirby(o) then return end
    local m = nearest_mario_state_to_object(o)
    if dist_between_objects(m.marioObj, o) < 1500 and o.oBooTargetOpacity == 255 and o.oOpacity == 60 then
        kirbyDeluxe.spawn_drop_star(o.oPosX, o.oPosY, o.oPosZ)
    end
end, "bhvMerryGoRoundBigBoo")

id_bhvGhostHuntBigBoo = hook_behavior(id_bhvGhostHuntBigBoo, OBJ_LIST_GENACTOR, false, nil, function (o)
    if not is_local_or_kirby(o) then return end
    local m = nearest_mario_state_to_object(o)
    if dist_between_objects(m.marioObj, o) < 1500 and o.oBooTargetOpacity == 255 and o.oOpacity == 60 then
        kirbyDeluxe.spawn_drop_star(o.oPosX, o.oPosY, o.oPosZ)
    end
end, "bhvGhostHuntBigBoo")

-- Eyerok
local EYEROK_INVINC_FRAMES =   15
local EYEROK_FULL_HEALTH =     6
local EYEROK_RADIUS =          300
local EYEROK_DROP_STAR_TIMER = 10
id_bhvEyerokHand = hook_behavior(id_bhvEyerokHand, OBJ_LIST_SURFACE, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, EYEROK_FULL_HEALTH, EYEROK_DROP_STAR_TIMER)
end, function (o)
    if o.oAnimState == 3 and o.oAction ~= EYEROK_HAND_ACT_ATTACKED then o.oKirbyInvicFrames = 0 end

    if o.oAction == EYEROK_HAND_ACT_SMASH and o.oGravity == -4 then
        kirbyDeluxe.spawn_drop_star(o.oPosX, o.oPosY, o.oPosZ, 3, 300)
    end

    if o.oAction == EYEROK_HAND_ACT_DOUBLE_POUND then
        if o.parentObj.oEyerokBossUnk108 ~= 0 and o.parentObj.oEyerokBossActiveHand == o.oBehParams2ndByte
         and o.parentObj.oEyerokBossUnk108 ~= o.oBehParams2ndByte and (o.oMoveFlags & OBJ_MOVE_MASK_ON_GROUND) ~= 0 and o.oEnemyLakituBlinkTimer == 0 then
            kirbyDeluxe.spawn_drop_star(o.oPosX, o.oPosY, o.oPosZ)
            o.oEnemyLakituBlinkTimer = 1
        elseif (o.oMoveFlags & OBJ_MOVE_MASK_ON_GROUND) == 0 and o.oEnemyLakituBlinkTimer ~= 0 then
            o.oEnemyLakituBlinkTimer = 0
        end
    end

    if o.oAction == EYEROK_HAND_ACT_FIST_SWEEP and o.oForwardVel > 10 and o.oForwardVel < 90 then
        kirbyDeluxe.spawn_drop_star_timer(o, EYEROK_DROP_STAR_TIMER, o.oPosX, o.oPosY, o.oPosZ)
    else
        o.oKirbyStarSpawnTimer = EYEROK_DROP_STAR_TIMER
    end

    kirbyDeluxe.update_boss_subhealth_system(o, EYEROK_RADIUS, EYEROK_INVINC_FRAMES, EYEROK_FULL_HEALTH, function (o)
        o.oInteractStatus = o.oInteractStatus | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB | ATTACK_PUNCH
    end, function (o)
        return o.oAnimState ~= 3
    end)
end, "bhvEyerokHand")

-- Wiggler
local WIGGLER_INVINC_FRAMES =   30
local WIGGLER_FULL_HEALTH =     6
local WIGGLER_DROP_STAR_TIMER = 10
local WIGGLER_RADIUS =          300
id_bhvWigglerHead = hook_behavior(id_bhvWigglerHead, OBJ_LIST_GENACTOR, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, WIGGLER_FULL_HEALTH, WIGGLER_DROP_STAR_TIMER * o.oHealth)
end, function (o)
    if o.header.gfx.scale.x == 1 then return end

    if o.oAction == WIGGLER_ACT_WALK and o.oWigglerTextStatus == WIGGLER_TEXT_STATUS_COMPLETED_DIALOG and o.header.gfx.scale.y == 4 and o.oVelY == 0 then
        local angle = o.oFaceAngleYaw + degrees_to_sm64(180)
        local x, y, z = o.oPosX + sins(angle) * WIGGLER_RADIUS, o.oPosY + 100, o.oPosZ + coss(angle) * WIGGLER_RADIUS
        local floor = find_floor_height(x, y, z)
        kirbyDeluxe.spawn_drop_star_timer(o, WIGGLER_DROP_STAR_TIMER * o.oHealth, x, floor, z)
    end
    
    kirbyDeluxe.update_boss_subhealth_system(o, WIGGLER_RADIUS, WIGGLER_INVINC_FRAMES, WIGGLER_FULL_HEALTH, function (o)
        cur_obj_play_sound_2(SOUND_OBJ_WIGGLER_ATTACKED)
        o.oWigglerWalkAnimSpeed = 0
        o.header.gfx.scale.y = 2
        o.oAction = WIGGLER_ACT_JUMPED_ON
        o.oForwardVel = 0
        o.oVelY = 45
        o.oWigglerSquishSpeed = 0
    end)
end, "bhvWigglerHead")

-- Bowser
local BOWSER_INVINC_FRAMES =   15
local BOWSER_FULL_HEALTH =     18
local BOWSER_RADIUS =          300

-- The fact that these constants aren't even exposed is rather strange.
local BOWSER_ACT_DEFAULT = 0
local BOWSER_ACT_THROWN = 1
local BOWSER_ACT_JUMP_ONTO_STAGE = 2
local BOWSER_ACT_DANCE = 3
local BOWSER_ACT_DEAD = 4
local BOWSER_ACT_WAIT = 5
local BOWSER_ACT_INTRO_WALK = 6
local BOWSER_ACT_CHARGE_MARIO = 7
local BOWSER_ACT_SPIT_FIRE_INTO_SKY = 8
local BOWSER_ACT_SPIT_FIRE_ONTO_FLOOR = 9
local BOWSER_ACT_HIT_EDGE = 10
local BOWSER_ACT_TURN_FROM_EDGE = 11
local BOWSER_ACT_HIT_MINE = 12
local BOWSER_ACT_BIG_JUMP = 13
local BOWSER_ACT_WALK_TO_MARIO = 14
local BOWSER_ACT_BREATH_FIRE = 15
local BOWSER_ACT_TELEPORT = 16
local BOWSER_ACT_QUICK_JUMP = 17
local BOWSER_ACT_UNUSED_SLOW_WALK = 18
local BOWSER_ACT_TILT_LAVA_PLATFORM = 19

id_bhvBowser = hook_behavior(id_bhvBowser, OBJ_LIST_GENACTOR, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, BOWSER_FULL_HEALTH, 1)
end, function (o)
    local isFinalHit = o.oBehParams2ndByte == 2 and o.oHealth == 1

    if (o.oAction == BOWSER_ACT_BIG_JUMP or o.oAction == BOWSER_ACT_JUMP_ONTO_STAGE or o.oAction == BOWSER_ACT_QUICK_JUMP)
    and (o.oMoveFlags & OBJ_MOVE_LANDED) ~= 0 and (o.oBehParams2ndByte ~= 1 and not isFinalHit) then
        kirbyDeluxe.spawn_drop_star(o.oPosX, o.oPosY, o.oPosZ, 5, 400)
    end

    if o.oAction == BOWSER_ACT_CHARGE_MARIO and o.oSubAction == 1 and not isFinalHit then
        kirbyDeluxe.spawn_drop_star_timer(o, 15, o.oPosX, o.oPosY, o.oPosZ)
    end

    if o.unused1 == 1 then -- Prevents Bowser from flying off stage and possibly rendering him a "zombie".
        local hitMineCond = o.oAction == BOWSER_ACT_HIT_MINE or o.oAction == BOWSER_ACT_DEAD
        if hitMineCond and o.unused1 == 1 then
            o.oForwardVel = 0
            if o.oSubAction < 3 then
                o.oMoveAngleYaw = o.oFaceAngleYaw
            end
        else
            o.unused1 = 0
        end
    end

    kirbyDeluxe.update_boss_subhealth_system(o, BOWSER_RADIUS, BOWSER_INVINC_FRAMES, BOWSER_FULL_HEALTH, function (o)
        if o.oHealth > 1 then create_sound_spawner(SOUND_GENERAL_GRAND_STAR_JUMP) end
        --cur_obj_play_sound_1
        o.oHealth = o.oHealth - 1
        if o.oHealth <= 0 then
            o.oAction = BOWSER_ACT_DEAD
        else
            o.oAction = BOWSER_ACT_HIT_MINE
        end
        o.oSubAction = 2
        o.oForwardVel = 0
        o.unused1 = 1
        o.oFaceAngleYaw = o.oMoveAngleYaw
        if is_nearest_mario_state_to_object(gMarioStates[0], o) then
            network_send_object(o, false)
        end
    end)
end, "bhvBowser")

-- Adds stars based on a given random condition for Bowser flames.
hook_event(HOOK_ON_OBJECT_UNLOAD, function (o)
    if obj_has_behavior_id(o, id_bhvFlameBowser) == 0 and obj_has_behavior_id(o, id_bhvFlameLargeBurningOut) == 0 then return end
    local nearestBowser = obj_get_nearest_object_with_behavior_id(o, id_bhvBowser)
    if nearestBowser.oBehParams2ndByte == 2 and nearestBowser.oHealth == 1 then return end
    if random_float() < 0.175 then
        kirbyDeluxe.spawn_drop_star(o.oPosX, o.oPosY, o.oPosZ)
    end
end)