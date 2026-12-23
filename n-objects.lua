-- This file defines custom objects used in "Kirby Deluxe!"

if incompatibilityCond or not charSelect then return 0 end

define_custom_obj_fields({oHasKirbySucked = 'u32', oKirbySuckPlayer = 'u32', oDededeHitEnemy = 'u32', oKirbySuckTimer = 'u32'})

E_MODEL_KIRBY_STAR = smlua_model_util_get_id("kirby_star_geo")
E_MODEL_KIRBY_AIR = smlua_model_util_get_id("kirby_air_geo")
E_MODEL_KIRBY_VORTEX = smlua_model_util_get_id("vortex_geo")
E_MODEL_DEDEDE_SPARK = smlua_model_util_get_id("dedede_spark_geo")
smlua_anim_util_register_animation('ANIM_KIRBY_STAR_LOOP',0,0,0,1,40,{ 
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,65535,65535,65535,
	65535,65535,65535,65535,65535,65535,0,0,65535,65535,65535,65535,65535,65535,65535,65535,0,0,
	63845,62061,60205,58303,56384,54481,52625,50842,49151,47634,46041,44385,42684,40959,39235,37534,35878,34284,
	32767,31251,29657,28001,26300,24576,22851,21150,19494,17901,16384,14867,13273,11617,9916,8192,6468,4767,3110,1517,0
},{1,0,1,1,1,2,40,3,10,43,40,53})

smlua_anim_util_register_animation('ANIM_KIRBY_CAP_LOOP',256,0,0,0,40,{ 
	0,0,0,65535,65535,65535,0,65535,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,65535,65535,65535,65535,65535,65535,65535,
	65535,65535,65535,65535,65535,65535,65535,65535,65535,0,0,65535,0,0,0,0,0,65535,
	65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,
	65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,65535,0,1517,3110,4767,6468,
	8192,9916,11617,13273,14867,16384,17901,19494,21150,22851,24576,26300,28001,29657,31251,32767,34284,35878,
	37534,39235,40959,42684,44385,46041,47634,49151,50668,52262,53918,55619,57343,59067,60768,62425,64018,0
},{1,0,1,1,1,2,41,3,41,44,41,85});

-- INHALE PARTICLES --
local function bhv_kirby_particle_init(o)
    cur_obj_scale(2)
end

local function bhv_kirby_particle_loop(o)
    local oP = o.parentObj
    local OBJ_SPEED, SCALE_SPEED = 10, 0.25
    
    o.oPosX = approach_f32(o.oPosX, oP.oPosX, OBJ_SPEED, OBJ_SPEED)
    o.oPosY = approach_f32(o.oPosY, oP.oPosY, OBJ_SPEED, OBJ_SPEED)
    o.oPosZ = approach_f32(o.oPosZ, oP.oPosZ, OBJ_SPEED, OBJ_SPEED)
    
    o.header.gfx.scale.x = approach_f32(o.header.gfx.scale.x, 0, SCALE_SPEED, SCALE_SPEED)
    o.header.gfx.scale.y = approach_f32(o.header.gfx.scale.y, 0, SCALE_SPEED, SCALE_SPEED)
    o.header.gfx.scale.z = approach_f32(o.header.gfx.scale.z, 0, SCALE_SPEED, SCALE_SPEED)
    
    obj_update_gfx_pos_and_angle(o)
    
    if o.header.gfx.scale.x <= 0 and o.header.gfx.scale.y <= 0  and o.header.gfx.scale.z <= 0 then
        obj_mark_for_deletion(o)
    end
end

id_bhvKirbyInhaleParticle_JJJ = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_kirby_particle_init, bhv_kirby_particle_loop, "bhvKirbyInhaleParticle_JJJ")

-- INHALE --
local function bhv_kirby_effect_init(o)
    cur_obj_scale(0)
    local m = get_mario_state_from_object(o.parentObj)
    if not m then obj_mark_for_deletion(o) end
end

local function bhv_kirby_effect_loop(o)
    local m = get_mario_state_from_object(o.parentObj)
    if not m then return end

    local radius = charSelect.character_get_current_number(m.playerIndex) == dededeCharID and 92 or 37.5
    o.oPosX, o.oPosY, o.oPosZ = m.pos.x + sins(m.faceAngle.y) * radius, m.pos.y + 75, m.pos.z + coss(m.faceAngle.y) * radius
    
    local pitch, yaw, roll = o.oTimer * 7500, m.faceAngle.y + degrees_to_sm64(90), degrees_to_sm64(90)
    obj_set_gfx_angle(o, pitch, yaw, roll)
    obj_set_face_angle(o, pitch, yaw, roll)
    
    local horizontalScale = (math.min(4, o.oTimer) / 4) * 0.1875
    
    o.header.gfx.scale.x = horizontalScale
    o.header.gfx.scale.y = (math.min(8, o.oTimer) / 8) * 0.2
    o.header.gfx.scale.z = horizontalScale
    
    local PLAYER_ANGLE_LIMIT = degrees_to_sm64(25)
    local randomLimit = math.random(-PLAYER_ANGLE_LIMIT, PLAYER_ANGLE_LIMIT)
    local angleSpawn = m.faceAngle.y + randomLimit
    if o.oTimer % 6 == 0 and o.header.gfx.scale.y >= 0.2 then
        spawn_non_sync_object(id_bhvKirbyInhaleParticle_JJJ, E_MODEL_WHITE_PARTICLE_SMALL, o.oPosX + sins(angleSpawn) * math.random(30, 175), o.oPosY - 25 + sins(randomLimit) * math.random(0, 100), o.oPosZ + coss(angleSpawn) * math.random(30, 175), function (oP) 
            oP.parentObj = o
            obj_set_billboard(oP)
        end)
    end
    
    obj_update_gfx_pos_and_angle(o)
    
    if m.action ~= ACT_KIRBY_INHALE then
        obj_mark_for_deletion(o)
    end
end

id_bhvKirbyInhale_JJJ = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_kirby_effect_init, bhv_kirby_effect_loop, "bhvKirbyInhale_JJJ")

-- STAR --
local function bhv_kirby_star_init(o)
    local m = get_mario_state_from_object(o.parentObj)
    if m then
        play_character_sound(m, CHAR_SOUND_PUNCH_YAH)
    end
    
    o.oFaceAngleRoll = 0
    o.oMoveAngleRoll = 0
    o.oBounciness = 0
    o.oDragStrength = 0
    o.oWallHitboxRadius = 60 * o.oBehParams
    
    o.oGravity = 0
    o.oFriction = 1
    o.oBuoyancy = 0
    o.oVelY = 0
    
    obj_set_billboard(o)
    
    local hitbox = get_temp_object_hitbox()
    hitbox.hurtboxRadius = 150 * o.oBehParams
    hitbox.hurtboxHeight = 300 * o.oBehParams
    hitbox.downOffset = 20
    hitbox.radius = 150 * o.oBehParams
    hitbox.height = 250 * o.oBehParams
    hitbox.damageOrCoinValue = 1
    obj_set_billboard(o)
    obj_set_hitbox(o, hitbox)
    
    cur_obj_scale(0)
    
    network_init_object(o, true, nil)
end

local objectLists = {
    OBJ_LIST_GENACTOR,
    OBJ_LIST_SURFACE,
    OBJ_LIST_PUSHABLE, 
    OBJ_LIST_PLAYER, 
}

local function determine_knockback_action_jjj(m, o, hurtMult)
    update_mario_sound_and_camera(m)
    -- Recreating "determine_knockback_action" because the function isn't exposed to LUA for whatever reason.
    local angleToObject = mario_obj_angle_to_object(m, o)
    local facingDYaw = angleToObject - m.faceAngle.y
    
    m.faceAngle.y = angleToObject
    
    local hurtMult = hurtMult or 1
    local hurtVel = hurtMult == 1 and 1 or (hurtMult * 2/3)
    if (m.action & (ACT_FLAG_SWIMMING | ACT_FLAG_METAL_WATER)) ~= 0 then
        if m.forwardVel < 28 * hurtVel then mario_set_forward_vel(m, 28 * hurtVel) end
        if m.pos.y >= o.oPosY then
            if m.vel.y < 20 * hurtVel then m.vel.y = 20 * hurtVel end
        else
            if m.vel.y > 0 then m.vel.y = 0 end
        end
    else
        if m.forwardVel < 16 * hurtVel then mario_set_forward_vel(m, 16 * hurtVel) end
    end
    
    local actionToSet = ACT_BACKWARD_GROUND_KB
    if -0x4000 <= facingDYaw and facingDYaw <= 0x4000 then
        m.forwardVel = -m.forwardVel
        if (m.action & ACT_FLAG_SWIMMING) ~= 0 then
            actionToSet = ACT_BACKWARD_WATER_KB
        elseif (m.action & ACT_FLAG_AIR) ~= 0 then
            actionToSet = hurtMult > 1 and ACT_HARD_BACKWARD_AIR_KB or ACT_BACKWARD_AIR_KB
        end
    else
        m.faceAngle.y = m.faceAngle.y + 0x8000
        actionToSet = hurtMult > 1 and ACT_HARD_FORWARD_GROUND_KB or ACT_FORWARD_GROUND_KB
        if (m.action & ACT_FLAG_SWIMMING) ~= 0 then
            actionToSet = hurtMult > 1 and ACT_HARD_FORWARD_AIR_KB or ACT_FORWARD_AIR_KB
        elseif (m.action & ACT_FLAG_AIR) ~= 0 then
            actionToSet = ACT_FORWARD_WATER_KB
        end
    end

    hurt_and_set_mario_action(m, actionToSet, 0, 4 * hurtMult)
end

local function bhv_kirby_star_loop(o)

    local SCALE_SIZE, SCALE_SPEED = 0.625 * o.oBehParams, 0.125 * o.oBehParams
    o.header.gfx.scale.x = approach_f32(o.header.gfx.scale.x, SCALE_SIZE, SCALE_SPEED, SCALE_SPEED)
    o.header.gfx.scale.y = approach_f32(o.header.gfx.scale.y, SCALE_SIZE, SCALE_SPEED, SCALE_SPEED)
    o.header.gfx.scale.z = approach_f32(o.header.gfx.scale.z, SCALE_SIZE, SCALE_SPEED, SCALE_SPEED)

    spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE, o.oPosX, o.oPosY + 30, o.oPosZ, function (o) end)
    smlua_anim_util_set_animation(o, "ANIM_KIRBY_STAR_LOOP")

    o.oPosY = o.oPosY + sins(o.oMoveAnglePitch) * o.oForwardVel
    obj_update_gfx_pos_and_angle(o)
    
    local hasAttacked = 0
    
    -- Recreating "obj_attack_collided_from_other_object", but taking intangibility into account.
    local numCollidedObjs = o.numCollidedObjs
    if numCollidedObjs ~= 0 then
        local other = o.collidedObjs[1]
        if other.oIntangibleTimer >= 0 and (other.oInteractType & INTERACT_PLAYER) == 0 then
            other.oInteractStatus = other.oInteractStatus | (ATTACK_PUNCH | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB)
            hasAttacked = 1
        end
    end
    
    for _, list in ipairs(objectLists) do
        local oHit = obj_get_first(list)
        while oHit do
            if o ~= oHit and oHit ~= o.parentObj then
                if obj_check_hitbox_overlap(o, oHit) and (oHit.header.gfx.node.flags & GRAPH_RENDER_INVISIBLE) == 0 then
                    if list == OBJ_LIST_PLAYER and gServerSettings.playerInteractions == PLAYER_INTERACTIONS_PVP then
                        local m = get_mario_state_from_object(oHit)
                        if m and m.playerIndex == 0 then
                            local p = gPlayerSyncTable[m.playerIndex]
                            if (m.action & ACT_FLAG_INTANGIBLE) == 0 and (m.action & ACT_FLAG_INVULNERABLE) == 0 and m.invincTimer == 0
                             and (m.flags & MARIO_VANISH_CAP) == 0 and (m.flags & MARIO_METAL_CAP) == 0 and m.action ~= ACT_BUBBLED
                             and p.kirbyCopyAbility_JJJ ~= KIRBY_COPY_GHOST and p.kirbyCopyAbility_JJJ ~= KIRBY_COPY_STEEL
                             and (o.oInteractionSubtype & INT_SUBTYPE_DELAY_INVINCIBILITY) == 0 then
                                hasAttacked = 1
                                determine_knockback_action_jjj(m, o)
                                play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 0.5)
                            end
                        end
                    elseif obj_has_behavior_id(oHit, id_bhvMrI) == 1 then
                        play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 0.5)
                        oHit.oAction = 3
                        hasAttacked = 1
                        break
                    else
                        if oHit.oHeldState == HELD_FREE and oHit.oIntangibleTimer >= 0 then
                            if (oHit.oInteractType == INTERACT_BREAKABLE or oHit.oInteractType == INTERACT_BULLY or oHit.oInteractType == INTERACT_SPINY_WALKING or obj_is_attackable(oHit))
                                and not is_no_hit_object(oHit) then
                                hasAttacked = 1
                                if oHit.oInteractType == INTERACT_BULLY then
                                    oHit.oFaceAngleYaw = o.oMoveAngleYaw
                                    oHit.oMoveAngleYaw = oHit.oFaceAngleYaw
                                    oHit.oForwardVel = o.oForwardVel * 1.5
                                    hasAttacked = 2
                                end
                                oHit.oInteractStatus = oHit.oInteractStatus | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB | ATTACK_PUNCH
                                play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 0.5)
                                if hasAttacked > 1 then break end
                            end
                        end
                    end
                end
            end
            oHit = obj_get_next(oHit)
        end
    end
    
    local pastX, pastZ = o.oPosX, o.oPosZ
    cur_obj_update_floor_and_walls()
    cur_obj_move_standard(78) -- Added so that the object can move on slopes
    
    if (o.oMoveFlags & OBJ_MOVE_HIT_WALL) ~= 0 or (o.oBehParams <= 1 and hasAttacked == 1) or hasAttacked >= 2 or ((pastX == o.oPosX) or (pastZ == o.oPosZ)) then -- Added failsafe for standstill star bullets.
        play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 1)
        spawn_mist_particles()
        spawn_triangle_break_particles(10, 139, 0.2, 3)
        obj_mark_for_deletion(o)
    end
end

id_bhvKirbyStar_JJJ = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_kirby_star_init, bhv_kirby_star_loop, "bhvKirbyStar_JJJ")

-- AIR --
local function bhv_kirby_air_init(o)

    o.oFaceAngleRoll = 0
    o.oMoveAngleRoll = 0
    o.oBounciness = 0
    o.oDragStrength = 0
    o.oWallHitboxRadius = 60
    
    o.oGravity = 0
    o.oFriction = 1
    o.oBuoyancy = 0
    o.oVelY = 0
    
    local hitbox = get_temp_object_hitbox()
    hitbox.hurtboxRadius = 75
    hitbox.hurtboxHeight = 150
    hitbox.radius = 75
    hitbox.height = 125
    hitbox.damageOrCoinValue = 1
    obj_set_billboard(o)
    obj_set_hitbox(o, hitbox)
    
    cur_obj_scale(2.5)
    
    network_init_object(o, true, nil)
end

local function bhv_kirby_air_loop(o)
    o.oPosX, o.oPosZ = o.oPosX + sins(o.oMoveAngleYaw) * o.oForwardVel, o.oPosZ + coss(o.oMoveAngleYaw) * o.oForwardVel
    obj_update_gfx_pos_and_angle(o)
    
    o.oForwardVel = approach_f32(o.oForwardVel, 0, 7.5, 7.5)
    
    local hasAttacked = obj_attack_collided_from_other_object(o)
    for _, list in ipairs(objectLists) do
        local oHit = obj_get_first(list)
        while oHit do
            if o ~= oHit then
                if oHit.oHeldState == HELD_FREE and obj_check_hitbox_overlap(o, oHit) then
                    if (oHit.oInteractType == INTERACT_BREAKABLE or obj_is_attackable(oHit)) and not is_no_hit_object(oHit) then
                        oHit.oInteractStatus = oHit.oInteractStatus | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB | ATTACK_PUNCH
                        hasAttacked = 1
                    end
                end
            end
            oHit = obj_get_next(oHit)
        end
    end
    
    cur_obj_update_floor_and_walls()
    
    if (o.oMoveFlags & OBJ_MOVE_HIT_WALL) ~= 0 or o.oForwardVel <= 0 or hasAttacked ~= 0 then
        spawn_mist_particles_variable(20, -20, 10)
        obj_mark_for_deletion(o)
    else
        if o.oForwardVel > 10 then
            spawn_non_sync_object(id_bhvMistParticleSpawner, E_MODEL_NONE, o.oPosX, o.oPosY - 25, o.oPosZ, function(o)
                o.oForwardVel = 0
            end)
        end
    end
    
end

id_bhvKirbyAir_JJJ = hook_behavior(nil, OBJ_LIST_PUSHABLE, true, bhv_kirby_air_init, bhv_kirby_air_loop, "bhvKirbyAir_JJJ")

-- Ability Star
local function bhv_kirby_ability_star_init(o)
    o.oFlags = (OBJ_FLAG_COMPUTE_ANGLE_TO_MARIO | OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE)

    o.oGravity = 1.2
    o.oFriction = 0.999
    o.oBuoyancy = 0.9
    o.oOpacity = 255

    local hitbox = get_temp_object_hitbox()
    --hitbox.interactType = INTERACT_CAP
    hitbox.downOffset = 0
    hitbox.damageOrCoinValue = 0
    hitbox.health = 0
    hitbox.numLootCoins = 0
    hitbox.radius = 80
    hitbox.height = 80
    hitbox.hurtboxRadius = 90
    hitbox.hurtboxHeight = 90
    obj_set_hitbox(o, hitbox)

    o.oVelY = 30
    o.oForwardVel = 10

    cur_obj_scale(1.1875)

    smlua_anim_util_set_animation(o, "ANIM_KIRBY_CAP_LOOP")
    obj_set_billboard(o)
    network_init_object(o, true, nil)
end

local function bhv_kirby_ability_star_loop(o)
    local stepCase = object_step()
    if (stepCase & 0x01) ~= 0 then
        play_sound(SOUND_GENERAL_COIN_DROP, o.header.gfx.cameraToObject)
        o.oVelY = 30
    end

    --if o.oTimer > 20 then cur_obj_become_tangible() end
    if o.oTimer > 500 then obj_flicker_and_disappear(o, 500) end
end

id_bhvKirbyAbilityStar_JJJ = hook_behavior(nil, OBJ_LIST_LEVEL, false, bhv_kirby_ability_star_init, bhv_kirby_ability_star_loop, "bhvKirbyAbilityStar_JJJ")

-- DEDEDE'S HAMMER COLLISION
local function bhv_dedede_hammer_init(o)
    o.oFaceAngleRoll = 0
    o.oMoveAngleRoll = 0
    o.oBounciness = 0
    o.oDragStrength = 0
    o.oWallHitboxRadius = 60
    
    o.oGravity = 0
    o.oFriction = 1
    o.oBuoyancy = 0
    o.oVelY = 0
    
    local sizeMult = o.oDededeHitEnemy == 2 and 2 or 1

    local hitbox = get_temp_object_hitbox()
    hitbox.hurtboxRadius = 100 / sizeMult
    hitbox.hurtboxHeight = 150 / sizeMult
    hitbox.downOffset = 0
    hitbox.radius = 100 / sizeMult
    hitbox.height = 150 / sizeMult
    hitbox.damageOrCoinValue = 1
    obj_set_hitbox(o, hitbox)
    
    network_init_object(o, true, nil)
end

local function bhv_dedede_hammer_loop(o)
    local m = get_mario_state_from_object(o.parentObj)
    if not m then return end
    if (o.oDededeHitEnemy and (o.oDededeHitEnemy == 1 or o.oDededeHitEnemy == 2)) or (o.oEnemyLakituBlinkTimer and o.oEnemyLakituBlinkTimer == 2) then
        local frame = m.marioObj.header.gfx.animInfo.animFrame
        if m.action ~= ACT_DEDEDE_HAMMER_SPIN and (m.action ~= ACT_DEDEDE_HAMMER_AIR or o.oTimer > 5) and m.action ~= ACT_GROUND_POUND and (m.action ~= ACT_GROUND_POUND_LAND or frame >= 3) and m.action ~= ACT_KIRBY_AIRRIDE_SPIN then
            obj_mark_for_deletion(o)
            return
        end
        
        o.oPosX = m.pos.x + sins(m.marioObj.header.gfx.angle.y) * (o.oDededeHitEnemy == 2 and 100 or 200)
        o.oPosY = m.pos.y
        o.oPosZ = m.pos.z + coss(m.marioObj.header.gfx.angle.y) * (o.oDededeHitEnemy == 2 and 100 or 200)
    else
        if o.oTimer > 5 then
            obj_mark_for_deletion(o)
            return
        end
    end

    obj_attack_collided_from_other_object(o)
    for _, list in ipairs(objectLists) do
        local oHit = obj_get_first(list)
        while oHit do
            if o ~= oHit then
                local isNotSwinging = (not o.oDededeHitEnemy or o.oDededeHitEnemy == 0) or o.oEnemyLakituBlinkTimer == 2
                --local isNotSwingingOnSurface = list == OBJ_LIST_SURFACE and ((not o.oDededeHitEnemy or o.oDededeHitEnemy == 0) or o.oEnemyLakituBlinkTimer == 2)
                --if isNotSwingingOnSurface and obj_has_behavior_id(oHit, id_bhvSmallWhomp) ~= 0 and oHit.oAction == 6 and oHit.oSubAction ~= 10 then -- Made separate to account for collision model.
                if obj_has_behavior_id(oHit, id_bhvSmallWhomp) ~= 0 and oHit.oAction == 6 and oHit.oSubAction ~= 10 then -- Made separate to account for collision model.
                    local _, surface = find_floor(o.oPosX, o.oPosY + 250, o.oPosZ)
                    if surface.object == oHit then djui_chat_message_create(tostring(o.oPosY - oHit.oPosY)) end
                    local dist = o.oPosY - oHit.oPosY
                    if m.marioObj.platform == oHit or ((dist >= 0 and dist <= 100) and surface.object == oHit) then
                        oHit.oNumLootCoins = 5
                        obj_spawn_loot_yellow_coins(oHit, 5, 20)
                        oHit.oAction = 8
                        obj_mark_for_deletion(o)
                        return
                    end
                else
                    if oHit.oHeldState == HELD_FREE and obj_check_hitbox_overlap(o, oHit) and (oHit.header.gfx.node.flags & GRAPH_RENDER_INVISIBLE) == 0 then
                        --if isNotSwingingOnSurface then

                        --else
                            if list == OBJ_LIST_PLAYER and gServerSettings.playerInteractions == PLAYER_INTERACTIONS_PVP then
                                local mOther = get_mario_state_from_object(oHit)
                                if mOther and mOther.playerIndex == 0 then
                                    local p = gPlayerSyncTable[mOther.playerIndex]
                                    if (mOther.action & ACT_FLAG_INTANGIBLE) == 0 and (mOther.action & ACT_FLAG_INVULNERABLE) == 0 and mOther.invincTimer == 0
                                     and (mOther.flags & MARIO_VANISH_CAP) == 0 and (mOther.flags & MARIO_METAL_CAP) == 0 and mOther.action ~= ACT_BUBBLED
                                     and p.kirbyCopyAbility_JJJ ~= KIRBY_COPY_GHOST and p.kirbyCopyAbility_JJJ ~= KIRBY_COPY_STEEL
                                     and (o.oInteractionSubtype & INT_SUBTYPE_DELAY_INVINCIBILITY) == 0 then
                                        determine_knockback_action_jjj(mOther, o, 3)
                                        play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 0.5)
                                    end
                                end
                            elseif obj_has_behavior_id(oHit, id_bhvWoodenPost) ~= 0 and oHit.oWoodenPostSpeedY == 0 and isNotSwinging then
                                play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 0.5)
                                play_sound(SOUND_GENERAL_POUND_WOOD_POST, oHit.header.gfx.cameraToObject)
                                oHit.oWoodenPostSpeedY = -190
                                oHit.oWoodenPostMarioPounding = 1
                            elseif (obj_has_behavior_id(oHit, id_bhvToadMessage) == 1 or obj_has_behavior_id(oHit, id_bhvBobombBuddy) == 1 or obj_has_behavior_id(oHit, id_bhvBobombBuddyOpensCannon) == 1) and isNotSwinging then
                                if oHit.header.gfx.scale.y == 1 then
                                    play_sound(SOUND_OBJ_STOMPED, oHit.header.gfx.cameraToObject)
                                    if obj_has_behavior_id(oHit, id_bhvBobombBuddy) == 1 or obj_has_behavior_id(oHit, id_bhvBobombBuddyOpensCannon) == 1 then
                                        play_sound(SOUND_OBJ_BOBOMB_BUDDY_TALK, oHit.header.gfx.cameraToObject) 
                                    else
                                        local toadChar = gCharacters[CT_TOAD]
                                        play_sound_with_freq_scale(toadChar.sounds[CHAR_SOUND_OOOF2], oHit.header.gfx.cameraToObject, toadChar.soundFreqScale)
                                    end
                                end
                                oHit.header.gfx.scale.y = 0.45
                                oHit.header.gfx.scale.x = 1.5
                                oHit.header.gfx.scale.z = 1.5
                            elseif obj_has_behavior_id(oHit, id_bhvMrI) == 1 then
                                if oHit.oAction ~= 3 then
                                    play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 0.5)
                                    oHit.oAction = 3
                                    --oHit.oDededeHitEnemy = 1
                                    break
                                end
                            else
                                --if (oHit.oInteractType == INTERACT_BREAKABLE or obj_is_attackable(oHit)) and obj_has_behavior_id(oHit, id_bhvBowser) == 0 then
                                    --oHit.oInteractStatus = oHit.oInteractStatus | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB | ATTACK_PUNCH
                                --end
                                if oHit.oHeldState == HELD_FREE and oHit.oIntangibleTimer >= 0 then
                                    if (oHit.oInteractType == INTERACT_BREAKABLE or oHit.oInteractType == INTERACT_BULLY or oHit.oInteractType == INTERACT_SPINY_WALKING or obj_is_attackable(oHit))
                                        and not is_no_hit_object(oHit) then
                                        if oHit.oInteractType == INTERACT_BULLY then
                                            oHit.oFaceAngleYaw = o.oMoveAngleYaw
                                            oHit.oMoveAngleYaw = oHit.oFaceAngleYaw
                                            oHit.oForwardVel = o.oForwardVel * 1.5
                                        end
                                        local interactionStatus = (INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB | ATTACK_PUNCH)
                                        if (oHit.oInteractStatus & interactionStatus) == 0 then
                                            play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 0.5)
                                        end
                                        oHit.oInteractStatus = oHit.oInteractStatus | interactionStatus
                                    end
                                end
                            end
                       -- end
                    end
                end
            end
            oHit = obj_get_next(oHit)
        end
    end
end

id_bhvDededeHammer_JJJ = hook_behavior(nil, OBJ_LIST_DESTRUCTIVE, false, bhv_dedede_hammer_init, bhv_dedede_hammer_loop, "bhvDededeHammer_JJJ")

-- SMALL SHOCKWAVE
function bhv_dedede_shock_wave_init(o)
    o.oOpacity = 255
    o.oFlags = (OBJ_FLAG_ACTIVE_FROM_AFAR | OBJ_FLAG_COMPUTE_DIST_TO_MARIO | OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE)
end

function bhv_dedede_shock_wave_loop(o)
    
    o.oBowserShockWaveUnkF4 = o.oTimer * 5;
    cur_obj_scale(o.oBowserShockWaveUnkF4)
    cur_obj_align_gfx_with_floor()

    local TIME_LIMIT = 30 * o.oGravity
    local shockLow, shockHigh = o.oBowserShockWaveUnkF4 * 4.5, o.oBowserShockWaveUnkF4 * 5
    if o.oTimer > TIME_LIMIT then
        o.oOpacity = o.oOpacity - 20
        if o.oOpacity <= 0 then
            obj_mark_for_deletion(o)
        end
    elseif o.oTimer < TIME_LIMIT and mario_is_in_air_action(gMarioStates[0]) == 0 then
        if shockLow < o.oDistanceToMario and o.oDistanceToMario < shockHigh and gServerSettings.playerInteractions == PLAYER_INTERACTIONS_PVP then
            gMarioStates[0].marioObj.oInteractStatus = gMarioStates[0].marioObj.oInteractStatus | INT_STATUS_HIT_BY_SHOCKWAVE
        end
    end

     -- Object collisions
    for _, list in ipairs(objectLists) do
        local oHit = obj_get_first(list)
        while oHit and list ~= OBJ_LIST_PLAYER do
            if o ~= oHit then
                local distanceToObject = lateral_dist_between_objects(o, oHit)
                local distY = o.oPosY - oHit.oPosY
                if (shockLow < distanceToObject and distanceToObject < shockHigh) and math.abs(distY) <= 100 and (oHit.header.gfx.node.flags & GRAPH_RENDER_INVISIBLE) == 0 then
                    if (oHit.oInteractType == INTERACT_BREAKABLE or obj_is_attackable(oHit)) and not is_no_hit_object(oHit) then
                        oHit.oInteractStatus = oHit.oInteractStatus | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB | ATTACK_PUNCH
                    end
                end
            end
            oHit = obj_get_next(oHit)
        end
    end
end

id_bhvDededeShockwave_JJJ = hook_behavior(nil, OBJ_LIST_DEFAULT, false, bhv_dedede_shock_wave_init, bhv_dedede_shock_wave_loop, "bhvDededeShockwave_JJJ")

-- BOUNCING FIREBALL RECREATION

local function bhv_dedede_bouncing_fireball_flame_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oInteractType = INTERACT_FLAME
    o.oGraphYOffset = 30
    obj_set_billboard(o)

    local hitbox = get_temp_object_hitbox()
    hitbox.downOffset = 25
    hitbox.radius = 50
    hitbox.height = 25
    obj_set_hitbox(o, hitbox)

    o.oWallHitboxRadius = 30
    o.oGravity          = -8
    o.oBounciness       = -1.5
    o.oDragStrength     = 1
    o.oFriction         = 1
    o.oBuoyancy         = 2
    if gServerSettings.playerInteractions == PLAYER_INTERACTIONS_PVP then
        o.oInteractType = INTERACT_FLAME
    end

    o.oForwardVel = 30
    o.oVelY = 60
    o.oAnimState = random_float() * 10

    --o.oHomeX = o.oPosX
    --o.oHomeY = o.oPosY
    --o.oHomeZ = o.oPosZ

    o.activeFlags = o.activeFlags | ACTIVE_FLAG_UNK9
end

local function bhv_dedede_bouncing_fireball_flame_loop(o)
    cur_obj_update_floor_and_walls()

    if o.oTimer > 45 then
        obj_mark_for_deletion(o)
    else
        if o.oTimer == 0 then
            play_sound(SOUND_OBJ_FLAME_BLOWN, o.header.gfx.cameraToObject)
        end
        if o.oBehParams ~= 0 then
            if o.oTimer < 5 then
                local fireball = spawn_sync_object(id_bhvDededeBouncingFireball_JJJ, E_MODEL_RED_FLAME, o.oHomeX, o.oHomeY, o.oHomeZ, function (oFire)
                    oFire.oMoveAngleYaw = o.oMoveAngleYaw
                    oFire.oIntangibleTimer = -1
                    oFire.oBehParams = 0
                end)
                local size = (10 - o.oTimer) * 0.425 * (o.oBehParams >= 3 and 0.75 or 1)
                obj_scale_xyz(fireball, size, size, size)
            end
        
            for _, list in ipairs(objectLists) do
                local oHit = obj_get_first(list)
                while oHit and list ~= OBJ_LIST_PLAYER do
                    if o ~= oHit then
                        if oHit.oHeldState == HELD_FREE and obj_check_hitbox_overlap(o, oHit) then
                            if (oHit.oInteractType == INTERACT_BREAKABLE or obj_is_attackable(oHit)) and not is_no_hit_object(oHit) then
                                oHit.oInteractStatus = oHit.oInteractStatus | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB | ATTACK_PUNCH
                                play_sound(SOUND_GENERAL_FLAME_OUT, oHit.header.gfx.cameraToObject)
                            end
                        end
                    end
                    oHit = obj_get_next(oHit)
                end
            end
        end
    end
    cur_obj_move_standard(78)
    o.oInteractStatus = 0

    o.oAnimState = o.oAnimState + 1
end

id_bhvDededeBouncingFireball_JJJ = hook_behavior(nil, OBJ_LIST_GENACTOR, false, bhv_dedede_bouncing_fireball_flame_init, bhv_dedede_bouncing_fireball_flame_loop, "bhvDededeBouncingFireball_JJJ")

-- MASKED DEDEDE SPARK
local function bhv_dedede_spark_init(o) o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE; obj_set_billboard(o); obj_scale(o, 1.5) end
local function bhv_dedede_spark_update(o) o.oTimer = o.oTimer + 2; if o.oTimer > 10 then obj_mark_for_deletion(o) end end
id_bhvDededeSpark_JJJ = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_dedede_spark_init, bhv_dedede_spark_update, "bhvDededeSpark_JJJ")