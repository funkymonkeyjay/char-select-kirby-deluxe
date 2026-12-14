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
    o.oKirbySubhealth = health
    o.oKirbyInvicFrames = 0
    o.oKirbyStarSpawnTimer = starSpawnTimer
    network_init_object(o, true, {"oKirbySubhealth", "oKirbyInvicFrames", "oKirbyStarSpawnTimer"})
end

_G.kirbyDeluxe.update_boss_subhealth_system = function (o, radius, fullInvicFrames, fullHealth, hurtFunction, allowHurtFunction)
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
                        local isDefeated = (o.oKirbySubhealth - hitPoints) <= 0 and o.oHealth == 1
                        play_kirby_sound(isDefeated and KIRBY_SOUND_BOSS_DEFEAT or KIRBY_SOUND_BOSS_HIT, o.header.gfx.pos, isDefeated and 2.5 or 1.75)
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
                    if currID.id ~= id_bhvMario and (currID.canDelete == nil or run_func_or_get_var(currID.canDelete, oOther, o)) then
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
local BOBOMB_INVINC_FRAMES =   15
local BOBOMB_FULL_HEALTH =     9
local BOBOMB_DROP_STAR_TIMER = 200
local BOBOMB_RADIUS =          200
id_bhvKingBobomb = hook_behavior(id_bhvKingBobomb, OBJ_LIST_GENACTOR, false, function (o)
    kirbyDeluxe.init_boss_subhealth_system(o, BOBOMB_FULL_HEALTH, 20)
end, function (o)
    if o.oIntangibleTimer < 0 then
        if o.oAction == 0 and o.oSubAction == 0 then o.oKirbySubhealth = BOBOMB_FULL_HEALTH end
        return
    end
    kirbyDeluxe.spawn_drop_star_timer(o, BOBOMB_DROP_STAR_TIMER, o.oPosX, o.oPosY, o.oPosZ, 3, 300, o.oMoveAngleYaw)
    kirbyDeluxe.update_boss_subhealth_system(o, BOBOMB_RADIUS, BOBOMB_INVINC_FRAMES, BOBOMB_FULL_HEALTH, function (o)
        cur_obj_play_sound_2(SOUND_OBJ_KING_BOBOMB_JUMP)
        cur_obj_init_animation_with_sound(2)
        o.oHeldState = HELD_THROWN
        o.oAction = 4
    end)
end, "bhvKingBobomb")