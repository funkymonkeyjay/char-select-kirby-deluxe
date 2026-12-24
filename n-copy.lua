--gPlayerSyncTable[0].kirbyCopyAbility_JJJ = 0
--gPlayerSyncTable[0].kirbyToAbility = 0

--gPlayerSyncTable[0].kirbyIsAbilityAction = false

ACT_KIRBY_GHOST = allocate_mario_action(ACT_FLAG_SWIMMING_OR_FLYING | ACT_FLAG_METAL_WATER)
ACT_KIRBY_GHOST_DASH = allocate_mario_action(ACT_FLAG_SWIMMING_OR_FLYING | ACT_FLAG_ATTACKING | ACT_FLAG_METAL_WATER)

hook_event(HOOK_ALLOW_FORCE_WATER_ACTION, function(m, isWater) if m.action == ACT_KIRBY_GHOST or m.action == ACT_KIRBY_GHOST_DASH then return false end end)

local toApplyVel = 0
function act_kirby_ghost(m)
    local isNotInCutscene = m.area.camera.cutscene == 0
    
	local p = gPlayerSyncTable[m.playerIndex]
    if p.kirbyCopyAbility_JJJ ~= KIRBY_COPY_GHOST then
        m.vel.y = 0
        return set_mario_action(m, ACT_FREEFALL, 0)
    end

    if m.actionTimer == 0 then   
        --intendedYaw = m.faceAngle.y 
        toApplyVel = m.vel.y
        m.actionTimer = 1
    end

    local verticalDir = 0
    if isNotInCutscene then
        if (m.controller.buttonDown & A_BUTTON) ~= 0 and m.pos.y < gPlayerSyncTable[m.playerIndex].kirbyPuffCeiling_JJJ then
            verticalDir = 24
        elseif (m.controller.buttonDown & Z_TRIG) ~= 0 then
            verticalDir = -24
        end
    end
    toApplyVel = math.lerp(toApplyVel, verticalDir, 0.1)
    m.vel.y = toApplyVel

    if m.pos.y == m.floorHeight and m.vel.y <= 0 then
        gPlayerSyncTable[m.playerIndex].kirbyPuffCeiling_JJJ = m.marioObj.header.gfx.pos.y + 1500
        perform_ground_step(m)
    else
        perform_air_step(m, 0)
    end

    local toSpeed = m.intendedMag/32 * 32

    if (m.controller.buttonPressed & B_BUTTON) ~= 0 and isNotInCutscene then
        return set_mario_action(m, ACT_KIRBY_GHOST_DASH, 0)
    end

    if is_anim_at_end(m) ~= 0 then
        set_mario_animation(m, CHAR_ANIM_WATER_IDLE)
    end

    m.forwardVel = math.lerp(m.forwardVel, toSpeed, 0.05)

    m.vel.x = math.lerp(m.vel.x, m.forwardVel * sins(m.intendedYaw), 0.1)
    m.vel.z = math.lerp(m.vel.z, m.forwardVel * coss(m.intendedYaw), 0.1)

    local dirAngle = (m.vel.z == 0 and m.vel.x == 0) and m.faceAngle.y or atan2s(m.vel.z, m.vel.x)
    m.faceAngle.y = approach_s16_symmetric(m.faceAngle.y, dirAngle, 1000)
    m.marioObj.header.gfx.angle.x = math.lerp(m.marioObj.header.gfx.angle.x, m.vel.y * 2400, 0.1)
    m.faceAngle.x = m.marioObj.header.gfx.angle.x
end

function act_kirby_ghost_dash(m)
	local p = gPlayerSyncTable[m.playerIndex]
    m.vel.y = 0

    if p.kirbyCopyAbility_JJJ ~= KIRBY_COPY_GHOST then    
        return set_mario_action(m, ACT_FREEFALL, 0)
    end

    if m.pos.y == m.floorHeight and m.vel.y <= 0 then
        perform_ground_step(m)
    else
        perform_air_step(m, 0)
    end

    local toSpeed = m.intendedMag/32 * 32

    local WAIT_TIMER = 5
    if m.actionTimer < WAIT_TIMER then
        m.forwardVel = -64
        m.actionTimer = m.actionTimer + 1
        if m.actionTimer >= WAIT_TIMER then
            play_sound(SOUND_ACTION_FLYING_FAST, m.marioObj.header.gfx.cameraToObject)
            m.forwardVel = 128
        end
    else
        queue_rumble_data_mario(m, 1, 1)
        m.forwardVel = math.lerp(m.forwardVel, 0, 0.05)
        if m.forwardVel <= 50 then
            set_mario_animation(m, CHAR_ANIM_SWIM_PART2)
            set_mario_action(m, ACT_KIRBY_GHOST, 0)
        else
            set_mario_animation(m, CHAR_ANIM_SWIM_PART1)
            set_mario_particle_flags(m, PARTICLE_DUST, 0)
        end
    end

    m.vel.x = math.lerp(m.vel.x, m.forwardVel * sins(m.faceAngle.y), 0.1)
    m.vel.z = math.lerp(m.vel.z, m.forwardVel * coss(m.faceAngle.y), 0.1)
end

hook_mario_action(ACT_KIRBY_GHOST, act_kirby_ghost)
hook_mario_action(ACT_KIRBY_GHOST_DASH, act_kirby_ghost_dash)

-- Copy Ability Handler for Kirby

KIRBY_COPY_NONE = 0
KIRBY_COPY_ANGEL = 1
KIRBY_COPY_STEEL = 2
KIRBY_COPY_GHOST = 3

local E_MODEL_KIRBY_WING =  smlua_model_util_get_id("kirby_wing_geo")
local E_MODEL_KIRBY_GHOST = smlua_model_util_get_id("kirby_ghost_geo")
local E_MODEL_KIRBY_METAL = smlua_model_util_get_id("kirby_metal_geo")

-- Library made by @wibblus, used to give Wing Kirby's leaf straps physics.
init_physbone_chain(E_MODEL_KIRBY_WING, 0)
init_physbone_chain(E_MODEL_KIRBY_WING, 1)

local UvScroll = require("/lib/uv-scroll") -- Library made by @djoslin, used to give Ghost Kirby's lower "bedsheet" torso a sort of animation.
UvScroll.hook_scrolling_function("kirby_ghost_Torso_mesh_layer_5_tri_0", function(input_vtx, original_uv, current_uv) local speed = 50; current_uv[1] = current_uv[1] + speed end)

-- API Function to prevent certain objects (mainly boss objects) from getting hit with projectiles the same way normal objects do.
local noHitObjects = {
    id_bhvBowser, id_bhvEyerokHand, id_bhvWigglerHead, id_bhvWigglerBody
}

_G.kirbyDeluxe.add_no_hit_object = function (id)
    return table.insert(noHitObjects, id)
end

function is_no_hit_object(o)
    for i = 1, #noHitObjects do
        local oIDCheck = noHitObjects[i]
        if obj_has_behavior_id(o, oIDCheck) ~= 0 then
            return true
        end
    end
    return false
end

local E_MODEL_FEATHER_PROYECTILE = smlua_model_util_get_id("wing_proyectile_geo")
id_bhvTreeLeaf = hook_behavior(id_bhvTreeLeaf, OBJ_LIST_UNIMPORTANT, false, nil, function (o) -- Allows for enemy collision!
    if o.oBehParams == 1 then
        o.oFaceAnglePitch = degrees_to_sm64(90) - (o.oVelY * 160)
        o.oFaceAngleRoll = 0
        local hasAttacked = obj_attack_collided_from_other_object(o)
        for _, list in ipairs({OBJ_LIST_GENACTOR, OBJ_LIST_SURFACE, OBJ_LIST_PUSHABLE, OBJ_LIST_PLAYER}) do
            local oHit = obj_get_first(list)
            while oHit do
                if o ~= oHit then
                    if oHit.oHeldState == HELD_FREE and obj_check_hitbox_overlap(o, oHit) then
                        --if (oHit.oInteractType == INTERACT_BREAKABLE or obj_is_attackable(oHit)) and obj_has_behavior_id(oHit, id_bhvBowser) == 0 and obj_has_behavior_id(oHit, id_bhvEyerokHand) == 0 then
                        if (oHit.oInteractType == INTERACT_BREAKABLE or obj_is_attackable(oHit)) and not is_no_hit_object(oHit) then
                            oHit.oInteractStatus = oHit.oInteractStatus | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED | INT_STATUS_TOUCHED_BOB_OMB | ATTACK_PUNCH
                            play_kirby_sound(KIRBY_SOUND_HIT, o.header.gfx.pos, 0.5)
                            hasAttacked = 1
                        end
                    end
                end
                oHit = obj_get_next(oHit)
            end
        end
        if hasAttacked == 1 then
            obj_mark_for_deletion(o)
        end
    end
end, "bhvTreeLeaf")

kirbyAbilityHooks = {
    [KIRBY_COPY_NONE] = {
        model = E_MODEL_KIRBY,
    },
    [KIRBY_COPY_ANGEL] = {
        model = E_MODEL_KIRBY_WING,
        icon = get_texture_info("KirbyDX_CopyWing"), 
        color = {r = 255, g = 96, b = 96}, 
        [HOOK_MARIO_UPDATE] = function (m)
            local idx = m.playerIndex
            --if idx ~= 0 then return end
            local p = gPlayerSyncTable[idx]
            m.flags = m.flags | MARIO_WING_CAP
            if m.action == ACT_FREEFALL and p.kirbyIsAbilityAction and idx == 0 then
                m.forwardVel = math.min(m.forwardVel, 12)
            elseif m.action == ACT_PLACING_DOWN and p.kirbyIsAbilityAction then
                smlua_anim_util_set_animation(m.marioObj, "KIRBY_WING_LEAF")
                m.marioBodyState.eyeState = 11
                if (m.input & INPUT_B_PRESSED) ~= 0 then
                    play_sound(SOUND_GENERAL_SWISH_AIR, m.marioObj.header.gfx.cameraToObject)
                    m.marioObj.header.gfx.animInfo.animID = -1
                    m.marioObj.header.gfx.animInfo.animFrame = 0
                    if m.playerIndex == 0 then
                        spawn_sync_object(id_bhvTreeLeaf, E_MODEL_FEATHER_PROYECTILE, m.pos.x + sins(m.faceAngle.y) * 50, m.pos.y + 40, m.pos.z + coss(m.faceAngle.y) * 50, function (o)
                            obj_scale_xyz(o, 1.5, 3, 1.5)
                            o.oForwardVel = 43.75
                            local angle = degrees_to_sm64(25)
                            o.oMoveAngleYaw = m.faceAngle.y + ((random_float() * angle * 2) - angle)
                            o.oVelY = random_float() * 30
                            o.oFaceAnglePitch = degrees_to_sm64(90)
                            o.oBehParams = 1
                        end)
                    end
                end
            elseif m.action == ACT_GROUND_POUND and m.prevAction == ACT_FLYING and p.kirbyIsAbilityAction and idx == 0 then
                set_mario_particle_flags(m, PARTICLE_DUST, 0)
                if m.actionState ~= 1 then
                    m.vel.y = 96
                    m.actionState = 1
                end
                m.vel.x = 64 * sins(m.faceAngle.y)
                m.vel.z = 64 * coss(m.faceAngle.y)
                m.vel.y = m.vel.y - 8
                m.faceAngle.z = m.faceAngle.z + 1000
                if (m.input & INPUT_B_PRESSED) ~= 0 and m.vel.y < -80 then
                    set_mario_action(m, ACT_FLYING, 0)
                    m.faceAngle.x = -10922
                    m.forwardVel = 64
                end
            elseif smlua_anim_util_get_current_animation_name(m.marioObj) == "KIRBY_WING_FLY_START" then
                set_mario_particle_flags(m, PARTICLE_SPARKLES, 0)
            elseif idx == 0 then
                p.kirbyIsAbilityAction = false
            end
        end,
        [HOOK_BEFORE_SET_MARIO_ACTION] = function (m, incomingAction)
            local p = gPlayerSyncTable[m.playerIndex]
            if incomingAction == ACT_KIRBY_PUFF then
                local ceilingValue = p.kirbyPuffCeiling_JJJ + 750
                local flapPosition = math.max(ceilingValue - m.pos.y, 0)
                local flapPower = flapPosition / 1000
                
                m.vel.y = 35 * math.clamp(flapPower, 0, 1)
                p.kirbyIsAbilityAction = true
                play_sound(SOUND_GENERAL_SWISH_WATER, m.marioObj.header.gfx.cameraToObject)

                return ACT_FREEFALL
            end
            if incomingAction == ACT_GROUND_POUND_LAND and p.kirbyIsAbilityAction then
                play_sound(SOUND_GENERAL_POUND_ROCK, m.marioObj.header.gfx.cameraToObject)
                spawn_sync_object(id_bhvDededeShockwave_JJJ, E_MODEL_BOWSER_WAVE, m.pos.x, m.pos.y, m.pos.z, function(o) o.oGravity = 0.125 end)
                return ACT_FORWARD_ROLLOUT
            end
            if incomingAction == ACT_GROUND_POUND and m.action == ACT_FLYING then
                p.kirbyIsAbilityAction = true
                return
            end
            if (incomingAction == ACT_PUNCHING and m.action ~= ACT_CROUCHING) or incomingAction == ACT_MOVE_PUNCHING then
                p.kirbyIsAbilityAction = true
                return ACT_PLACING_DOWN
            end
            if incomingAction == ACT_DIVE or (incomingAction == ACT_JUMP_KICK and m.action ~= ACT_KIRBY_PUFF) then
                m.forwardVel = m.forwardVel < 75 and 75 or m.forwardVel
                m.faceAngle.x, m.faceAngle.z = m.pos.y == m.floorHeight and 1800 or 0, 0
                play_sound(SOUND_ACTION_FLYING_FAST, m.marioObj.header.gfx.cameraToObject)
                set_mario_particle_flags(m, PARTICLE_DUST, 0)
                m.vel.y = 50
                return ACT_FLYING
            end
        end, 
    },
    [KIRBY_COPY_STEEL] = {
        model = E_MODEL_KIRBY_METAL,
        icon = get_texture_info("KirbyDX_CopyMetal"), 
        color = {r = 80, g = 255, b = 80}, 
        [HOOK_MARIO_UPDATE] = function (m)
            m.flags = m.flags | MARIO_METAL_CAP

            local idx = m.playerIndex
            local p = gPlayerSyncTable[idx]

            if m.action == ACT_WALKING then
                m.marioObj.header.gfx.animInfo.animAccel = m.marioObj.header.gfx.animInfo.animAccel * 0.625
            end

            if p.kirbyIsAbilityAction and (m.action == ACT_BUTT_SLIDE_AIR or m.action == ACT_BUTT_SLIDE or m.action == ACT_BUTT_SLIDE_STOP) then
                if m.action == ACT_BUTT_SLIDE then
                    m.slideVelX = m.slideVelX * 1.05
                    m.slideVelZ = m.slideVelZ * 1.05
                end
                p.kirbyScaleY = 1000; m.marioObj.header.gfx.scale.y = 1
                --m.marioBodyState.torsoAngle.x, m.marioBodyState.torsoAngle.y, m.marioBodyState.torsoAngle.z = 0, 0, 0
                m.marioObj.header.gfx.animInfo.animAccel = ((math.abs(m.forwardVel) - 4) / 46) * 111411.2
                m.marioBodyState.eyeState = 10
                if m.action ~= ACT_BUTT_SLIDE_AIR then
                    if (m.input & INPUT_A_DOWN) ~= 0 then
                        set_mario_action(m, ACT_JUMP, 0)
                    end
                    if (m.input & INPUT_B_PRESSED) ~= 0 and find_floor_slope(m, 0) < 6000 then
                        play_character_sound(m, CHAR_SOUND_YAH_WAH_HOO)
                        m.vel.y = 45
                        m.forwardVel = 50
                        set_mario_particle_flags(m, PARTICLE_MIST_CIRCLE, 0)
                        set_mario_action(m, ACT_BUTT_SLIDE_AIR, 0)
                    end
                end
            elseif idx == 0 then
                p.kirbyIsAbilityAction = false
            end
        end,
        [HOOK_BEFORE_SET_MARIO_ACTION] = function (m, incomingAction)
            local idx = m.playerIndex
            if idx ~= 0 then return end
            if gPlayerSyncTable[0].kirbyIsAbilityAction and incomingAction == ACT_BUTT_SLIDE_STOP then
                return ACT_JUMP
            end
            if (incomingAction == ACT_PUNCHING and m.action ~= ACT_CROUCHING) or incomingAction == ACT_MOVE_PUNCHING
             or incomingAction == ACT_DIVE or (incomingAction == ACT_JUMP_KICK and m.action ~= ACT_KIRBY_PUFF) then
                play_character_sound(m, CHAR_SOUND_YAH_WAH_HOO)
                m.vel.y = 75
                m.forwardVel = 50
                gPlayerSyncTable[0].kirbyIsAbilityAction = true
                set_mario_particle_flags(m, PARTICLE_DUST, 0)
                play_sound(SOUND_ACTION_METAL_LANDING, m.marioObj.header.gfx.cameraToObject)
                return ACT_BUTT_SLIDE_AIR
            end
        end, 
        [HOOK_BEFORE_PHYS_STEP] = function(m, stepType)
            local hScale, vScale = 1.0, 1.0

			if m.action == ACT_KIRBY_PUFF then
				vScale = vScale * (m.vel.y > 0 and 0.7 or 1.2)
			else
				if m.vel.y > 0 then vScale = vScale * 0.9375 end
			end
			if (m.action & ACT_FLAG_AIR) == 0 and m.action ~= ACT_KIRBY_SLIDE and m.action ~= ACT_BUTT_SLIDE and m.action ~= ACT_BUTT_SLIDE_AIR then
				hScale = hScale * 0.625
			end

            m.vel.x = m.vel.x * hScale
            m.vel.y = m.vel.y * vScale
            m.vel.z = m.vel.z * hScale
        end,
    },
    [KIRBY_COPY_GHOST] = {
        model = E_MODEL_KIRBY_GHOST,
        icon = get_texture_info("KirbyDX_CopyGhost"), 
        color = {r = 128, g = 128, b = 255}, 
        [HOOK_MARIO_UPDATE] = function (m)
            m.capTimer = 0
            m.flags = m.flags | MARIO_VANISH_CAP

            -- Allow ability removal despite never idling
            if m.controller.buttonDown & L_TRIG ~= 0 and m.pos.y < m.floorHeight + 50 then
                return set_mario_action(m, ACT_KIRBY_HELLO, 0)
            end
        end,
        [HOOK_BEFORE_SET_MARIO_ACTION] = function (m, incomingAction)
            local currLevel = gNetworkPlayers[m.playerIndex].currLevelNum
		    if incomingAction == ACT_STAR_DANCE_EXIT and (currLevel == LEVEL_BOWSER_1 or currLevel == LEVEL_BOWSER_2) then return ACT_KIRBY_DANCE_KEY end

            if incomingAction ~= ACT_KIRBY_GHOST_DASH and incomingAction ~= ACT_KIRBY_HELLO and incomingAction ~= ACT_READING_NPC_DIALOG
            and incomingAction ~= ACT_READING_AUTOMATIC_DIALOG and incomingAction ~= ACT_READING_SIGN and incomingAction ~= ACT_DECELERATING and (incomingAction & ACT_FLAG_INTANGIBLE) == 0 then
                --return set_mario_action(m, ACT_KIRBY_GHOST, 0)
                return ACT_KIRBY_GHOST
            end
		end,
        [HOOK_ALLOW_INTERACT] = function (m, o, intType)
            if m.action == ACT_KIRBY_GHOST and m.pos.y > m.waterLevel then
                if obj_has_behavior_id(o, id_bhvDoorWarp) ~= 0 then
                    set_mario_action(m, ACT_DECELERATING, 0)
                    interact_warp_door(m, 0, o)
                elseif obj_has_behavior_id(o, id_bhvDoor) ~= 0 or obj_has_behavior_id(o, id_bhvStarDoor) ~= 0 then
                    set_mario_action(m, ACT_DECELERATING, 0)
                    interact_door(m, 0, o)
                elseif obj_has_behavior_id(o, id_bhvWarp) ~= 0 then
                    set_mario_action(m, ACT_DECELERATING, 0)
                    interact_warp(m, 0, o)
                end
            end
        end, 
    },
}

function config_kirby_model(modelId)
    charSelect.character_add_caps(modelId, kirbyCaps)
    charSelect.character_add_voice(modelId, KIRBY_VOICETABLE)
    charSelect.character_add_animations(modelId, kirbyAnims.anims, kirbyAnims.eyes)

    for i = 1, #KIRBY_PALETTES do
        charSelect.character_add_palette_preset(modelId, KIRBY_PALETTES[i], KIRBY_PALETTES[i].name)
    end
end

-- Mirror base kirby stuff to models
for _, copy in pairs(kirbyAbilityHooks) do
    config_kirby_model(copy.model)
end

function call_kirby_copy_hook(index, hook, ...)
    local copyData = kirbyAbilityHooks[gPlayerSyncTable[index].kirbyCopyAbility_JJJ]
    if not copyData or not copyData[hook] then return end
    return copyData[hook](...)
end

-- Creates a new entry in the ability hooks and returns the ID
local function allocate_kirby_copy(modelId, icon, color)
    if not modelId then
        modelId = E_MODEL_KIRBY
    else
        config_kirby_model(modelId)
    end
    local copyNum = #kirbyAbilityHooks + 1
    kirbyAbilityHooks[copyNum] = {model = modelId, icon = icon, color = color}
    return copyNum
end

local function hook_kirby_copy(copyID, hook, func)
    if not kirbyAbilityHooks[copyID] then return end
    kirbyAbilityHooks[copyID][hook] = func
end

--_G.kirbyDeluxe = {
kirbyDeluxe.allocate_kirby_copy = allocate_kirby_copy
kirbyDeluxe.hook_kirby_copy = hook_kirby_copy
--}

-- Character Select hook to remove powerups + Dedede hammer on character change.
charSelect.hook_on_character_change(function (currChar, prevChar)
    local p, m = gPlayerSyncTable[0], gMarioStates[0]
    p.kirbyMouthCounter_JJJ = 0
    
    p.dededeIsHammer_JJJ = false
    if currChar == kirbyCharID or currChar == dededeCharID then
        if currChar == kirbyCharID and p.kirbyCopyAbility_JJJ ~= 0 and not is_moveset_off() then
            m.flags = m.flags & ~(MARIO_WING_CAP | MARIO_METAL_CAP | MARIO_VANISH_CAP)
            kirby_remove_ability(m)
        end
        p.kirbyToAbility = 0
        m.marioBodyState.punchState = 0 -- Reset punchState for local player.
    end
    
end)