if incompatibilityCond then return 0 end

-- King Dedede specific actions, made for organization purposes.

ACT_DEDEDE_JUMP = allocate_mario_action(ACT_FLAG_AIR | ACT_FLAG_ATTACKING | ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION)

function act_dedede_jump(m)
    local idx = m.playerIndex
    gPlayerSyncTable[idx].dededeHasSuperJump_JJJ = true

    if m.vel.y > 0 then
        gPlayerSyncTable[idx].kirbyPuffCeiling_JJJ = m.marioObj.header.gfx.pos.y
    end

    if m.actionState == 0 then -- Startup
        gPlayerSyncTable[idx].kirbyScaleY = 750; m.marioObj.header.gfx.scale.y = 0.75
        if m.actionTimer == 0 then set_mario_animation(m, CHAR_ANIM_CROUCHING) end -- Resets the frame timer, don't know why this works.
        set_mario_animation(m, CHAR_ANIM_DEDEDE_JUMP_START)
        m.actionTimer = m.actionTimer + 1
        if m.actionTimer > 10 then
            m.actionState = 1
            m.actionTimer = 0
            play_mario_sound(m, SOUND_ACTION_TERRAIN_JUMP, CHAR_SOUND_YAH_WAH_HOO)
            m.vel.y = 128
        end
    elseif m.actionState == 1 then -- Jump
        gPlayerSyncTable[idx].kirbyScaleY = 1250
        set_mario_animation(m, CHAR_ANIM_DEDEDE_JUMP)
        if (m.input & INPUT_Z_PRESSED) ~= 0 then
            return set_mario_action(m, ACT_GROUND_POUND, 0)
        end
    end

    local stepCase = perform_air_step(m, AIR_STEP_CHECK_LEDGE_GRAB | AIR_STEP_CHECK_HANG)
    if stepCase ~= AIR_STEP_LANDED then
        update_air_without_turn(m)
    end

    if m.actionState == 1 and stepCase == AIR_STEP_LANDED then
        queue_rumble_data_mario(m, 5, (m.flags & MARIO_METAL_CAP) ~= 0 and 160 or 80)
        if should_get_stuck_in_ground(m) ~= 0 then
            play_character_sound(m, CHAR_SOUND_OOOF2)
            set_mario_particle_flags(m, PARTICLE_MIST_CIRCLE, 0)
            set_mario_action(m, ACT_BUTT_STUCK_IN_GROUND, 0)
            return
        end
        set_mario_action(m, ACT_DEDEDE_JUMP_LAND, 0)
    end
end

hook_mario_action(ACT_DEDEDE_JUMP, {every_frame = act_dedede_jump, gravity = function (m) 
	m.vel.y = m.vel.y - 6
	if m.vel.y < -120 then
		m.vel.y = -120
	end
end})

ACT_DEDEDE_JUMP_LAND = allocate_mario_action(ACT_FLAG_ATTACKING)

function act_dedede_jump_land(m)
    local idx = m.playerIndex
    gPlayerSyncTable[idx].dededeHasSuperJump_JJJ = false

    set_mario_animation(m, CHAR_ANIM_DEDEDE_JUMP_LAND)

    if m.actionTimer == 0 then
        gPlayerSyncTable[idx].kirbyScaleY = 250; m.marioObj.header.gfx.scale.y = 0.25
        
        set_mario_particle_flags(m, PARTICLE_MIST_CIRCLE, 0)
        if (idx == 0) then
            if (m.flags & MARIO_METAL_CAP) ~= 0 then
                spawn_sync_object(id_bhvDededeShockwave_JJJ, E_MODEL_BOWSER_WAVE, m.pos.x, m.pos.y, m.pos.z, function(o) o.oGravity = 1 end)
                set_camera_shake_from_hit(SHAKE_LARGE_DAMAGE)
            else
                set_camera_shake_from_hit(SHAKE_ENV_BOWSER_JUMP)
            end
        end
        if (m.flags & MARIO_METAL_CAP) ~= 0 then
            play_sound(SOUND_OBJ_BOWSER_WALK, m.marioObj.header.gfx.cameraToObject)
        else
            play_mario_heavy_landing_sound(m, SOUND_ACTION_TERRAIN_HEAVY_LANDING)
        end

        m.actionTimer = 1
    end

    m.vel.x, m.vel.z = 0, 0
    m.forwardVel = 0
    if is_anim_at_end(m) == 1 then set_mario_action(m, ACT_IDLE, 0) end
end

hook_mario_action(ACT_DEDEDE_JUMP_LAND, act_dedede_jump_land, INT_GROUND_POUND)

ACT_DEDEDE_FULL_AIM = allocate_mario_action(ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION | ACT_FLAG_CONTROL_JUMP_HEIGHT)

function act_dedede_full_aim(m)
    local steepFloorCond = m.pos.y == m.floorHeight and (mario_floor_is_steep(m) == 1 or should_begin_sliding(m) == 1)
	if steepFloorCond then
		return set_mario_action(m, ACT_BEGIN_SLIDING, 0)
	end

    mario_drop_held_object(m)

    if (m.input & INPUT_B_PRESSED) ~= 0 then
        queue_rumble_data_mario(m, 5, 15)
        set_mario_action(m, ACT_JUMP_KICK, 0)
    end

    m.vel.x, m.vel.z = 0, 0
	m.forwardVel = 0

	if (m.faceAngle.y > m.intendedYaw - 1500 and m.faceAngle.y < m.intendedYaw + 1500) or m.pos.y ~= m.floorHeight then
		set_mario_animation(m, CHAR_ANIM_DEDEDE_FULL_IDLE)
	else
        local angleDiff = (sm64_to_degrees(m.faceAngle.y) - sm64_to_degrees(m.intendedYaw) + 180 + 360) % 360 - 180
        local toAnim = angleDiff < 0 and CHAR_ANIM_DEDEDE_FULL_MOVE_LEFT or CHAR_ANIM_DEDEDE_FULL_MOVE_RIGHT
		set_mario_anim_with_accel(m, toAnim, m.intendedMag * 2000)
		play_step_sound(m, 13, 26)
	end

    m.faceAngle.y = approach_s16_symmetric(m.faceAngle.y, m.intendedYaw, 750)

	perform_air_step(m, 0)
end

hook_mario_action(ACT_DEDEDE_FULL_AIM, {every_frame = act_dedede_full_aim, gravity = function (m)
	m.vel.y = m.vel.y - 4
	if m.vel.y < -75 then
		m.vel.y = -75
	end
end})

ACT_DEDEDE_DIVE_SLIDE = allocate_mario_action(ACT_FLAG_MOVING | ACT_FLAG_DIVING | ACT_FLAG_ATTACKING)

local function act_dedede_dive_slide(m) -- Pretty much the same as ACT_DIVE_SLIDE but without the rollout + some minor tweaks.
    local idx = m.playerIndex
    if not m then return 0 end

    if m.actionTimer == 0 then
        -- TODO: possibly spawn Dropped Stars
        play_mario_landing_sound_once(m, SOUND_ACTION_TERRAIN_STUCK_IN_GROUND)
        if idx == 0 then set_camera_shake_from_hit(SHAKE_SMALL_DAMAGE) end
        m.actionTimer = 1
    end

    if update_sliding(m, 14) ~= 0 and is_anim_at_end(m) ~= 0 then
        mario_set_forward_vel(m, 0)
        set_mario_action(m, ACT_STOMACH_SLIDE_STOP, 0)
    end

    if mario_check_object_grab(m) ~= 0 then
        mario_grab_used_object(m)
        if m.heldObj then
            m.marioBodyState.grabPos = GRAB_POS_LIGHT_OBJ
        end
        return 1
    end

    m.vel.x, m.vel.z = m.vel.x / 2, m.vel.z / 2

    common_slide_action(m, ACT_STOMACH_SLIDE_STOP, ACT_FREEFALL, CHAR_ANIM_DIVE)
    return 0
end

hook_mario_action(ACT_DEDEDE_DIVE_SLIDE, {every_frame = act_dedede_dive_slide, gravity = function (m)
	m.vel.y = m.vel.y - 4
	if m.vel.y < -75 then
		m.vel.y = -75
	end
end}, INT_FAST_ATTACK_OR_SHELL)

ACT_DEDEDE_HAMMER_SPIN = allocate_mario_action(ACT_FLAG_MOVING | ACT_FLAG_ATTACKING)

local intendedYaw = 0
function act_dedede_hammer_spin(m)
    if m.actionTimer == 0 then
        m.twirlYaw = m.marioObj.header.gfx.angle.y
        spawn_sync_object(id_bhvDededeHammer_JJJ, E_MODEL_NONE, m.pos.x + sins(m.faceAngle.y) * 200, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 200, function (o)
            o.parentObj = m.marioObj
            o.oDededeHitEnemy = 1
        end)
    end

    if m.intendedMag > 0 then intendedYaw = m.intendedYaw end

    m.actionTimer = m.actionTimer + 1
    if m.actionTimer > 110 then
        m.faceAngle.y = intendedYaw
        play_character_sound(m, CHAR_SOUND_WHOA)
        return set_mario_action(m, ACT_DEDEDE_DIZZY, 0)
    end

    if math.sqrt(m.vel.x^2 + m.vel.z^2) > 48 then
        if m.flags & MARIO_METAL_CAP ~= 0 then
            if m.playerIndex == 0 and m.actionTimer % 3 == 0 then
                local angle = atan2s(m.vel.x, m.vel.z)
                play_sound(SOUND_GENERAL_FLAME_OUT, m.marioObj.header.gfx.cameraToObject)
                spawn_sync_object(id_bhvFlameBouncing, E_MODEL_BLUE_FLAME, m.pos.x - sins(intendedYaw) * 150, m.pos.y, m.pos.z - coss(intendedYaw) * 150, function (o)
                    o.oMoveAngleYaw = -angle
                    o.header.gfx.scale.x = 3
                    o.oTimer = 290
                    if gServerSettings.playerInteractions ~= PLAYER_INTERACTIONS_PVP then
                        o.oIntangibleTimer = -1
                    end
                end)
            end
            set_mario_particle_flags(m, PARTICLE_FIRE, 0)
        end
        set_mario_particle_flags(m, PARTICLE_DUST, 0)
        queue_rumble_data_mario(m, 5, (m.flags & MARIO_METAL_CAP) ~= 0 and 7 or 15)
    end

    if (m.input & INPUT_A_PRESSED) ~= 0 then
        m.faceAngle.y = intendedYaw
        m.forwardVel = math.sqrt(m.vel.x^2 + m.vel.z^2) * 1.2
		return set_mario_action(m, ACT_JUMP, 0)
	end

	if (m.controller.buttonPressed & L_TRIG) ~= 0 then
		m.forwardVel = math.min(m.forwardVel + 12, 100)
	end

    if mario_floor_is_steep(m) ~= 0 or should_begin_sliding(m) ~= 0 then
        m.faceAngle.y = intendedYaw
        m.slideVelX = m.vel.x
        m.slideVelZ = m.vel.z
        return set_mario_action(m, ACT_STOMACH_SLIDE, 0)
    end

    set_mario_animation(m, CHAR_ANIM_DEDEDE_SPIN)

    m.vel.x = math.lerp(m.vel.x, sins(intendedYaw) * m.forwardVel, 0.05)
    m.vel.z = math.lerp(m.vel.z, coss(intendedYaw) * m.forwardVel, 0.05)
    m.forwardVel = m.forwardVel - 1
    if m.forwardVel <= 0 then
        m.faceAngle.y = m.marioObj.header.gfx.angle.y
        return set_mario_action(m, ACT_IDLE, 0)
    end

    local stepCase = perform_ground_step(m)
    if stepCase == GROUND_STEP_LEFT_GROUND then
        m.faceAngle.y = intendedYaw
        set_mario_action(m, ACT_FREEFALL, 0)
        set_character_animation(m, CHAR_ANIM_GENERAL_FALL)
        return
    elseif (stepCase == GROUND_STEP_HIT_WALL or m.wall ~= nil) and math.sqrt(m.vel.x^2 + m.vel.z^2) > 15 then
        play_sound(SOUND_ACTION_HIT, m.marioObj.header.gfx.cameraToObject)
        m.vel.x = -m.vel.x * 1.25
        m.vel.z = -m.vel.z * 1.25
    end

    m.twirlYaw = m.twirlYaw + (8000 * (m.forwardVel / 64))
    m.marioObj.header.gfx.angle.y = m.twirlYaw

    local twirlTimer = math.floor(m.marioObj.header.gfx.angle.y / 32768) % 2
	if twirlTimer == 0 then
        if m.actionState == 0 then 
			play_sound(SOUND_ACTION_TWIRL, m.marioObj.header.gfx.cameraToObject)
			m.actionState = 1
		end
    else
		m.actionState = 0
    end

	return false
end

hook_mario_action(ACT_DEDEDE_HAMMER_SPIN, act_dedede_hammer_spin, INT_FAST_ATTACK_OR_SHELL)

ACT_DEDEDE_DIZZY = allocate_mario_action(ACT_FLAG_MOVING)

function act_dedede_dizzy(m)
    if not m then return 0 end
    common_ground_knockback_action(m, CHAR_ANIM_DEDEDE_DIZZY, 20, 1, m.actionArg) -- TODO: custom anim
    return 0
end

hook_mario_action(ACT_DEDEDE_DIZZY, act_dedede_dizzy)

ACT_DEDEDE_GORDO = allocate_mario_action(ACT_FLAG_MOVING)

function act_dedede_gordo(m)
    set_mario_animation(m, CHAR_ANIM_DEDEDE_GORDO)
    m.actionTimer = m.actionTimer + 1
    if m.actionTimer == 30 then
        -- TODO: spawn Gordo object, at 4.5 * 30 frames, set to Searches, then check if m.action == ACT_DEDEDE_HAMMER_FLIP then throw the object.
    elseif m.actionTimer >= 135 and m.actionTimer % 5 == 0 then
        for i = 0, 2 do
            -- 135
            -- 150
            spawn_non_sync_object(id_bhvWhitePuff1, E_MODEL_WHITE_PARTICLE_SMALL, m.pos.x, m.pos.y + 150, m.pos.z, function(o)
                o.oVelY = 12 + 12 * random_float()
                o.oForwardVel = 12 + 12 * random_float()
                o.oMoveAngleYaw = random_u16()
            end)
        end
    end
    if m.actionTimer > 5 * 30 then
        if m.playerIndex == 0 then
            set_camera_shake_from_point(SHAKE_POS_LARGE, m.pos.x, m.pos.y, m.pos.z);
            local explosion = spawn_sync_object(id_bhvExplosion, E_MODEL_EXPLOSION, m.pos.x, m.pos.y + 75, m.pos.z, nil)
            if explosion then
                explosion.oGraphYOffset = explosion.oGraphYOffset + 100
            end
        end
        create_sound_spawner(SOUND_GENERAL_BOWSER_BOMB_EXPLOSION)

        m.hurtCounter = m.hurtCounter + 12
        return set_mario_action(m, ACT_KIRBY_HURT_BACKWARD, 0)
    end
    if (m.controller.buttonDown & Z_TRIG) == 0 or (m.controller.buttonDown & B_BUTTON) == 0 then
        return set_mario_action(m, ACT_DEDEDE_HAMMER_FLIP, m.actionTimer)
    end
    if m.intendedMag > 0 then
        m.vel.x = approach_s16_symmetric(m.vel.x, sins(m.intendedYaw) * 2, 750)
        m.vel.z = approach_s16_symmetric(m.vel.z, coss(m.intendedYaw) * 2, 750)
        m.faceAngle.y = approach_s16_symmetric(m.faceAngle.y, m.intendedYaw, 88)
    else
        m.vel.x, m.vel.z = 0, 0
    end
    local stepCase = perform_ground_step(m)
    if stepCase == GROUND_STEP_LEFT_GROUND then
        set_mario_action(m, ACT_FREEFALL, 0)
    elseif stepCase == GROUND_STEP_HIT_WALL then
        m.vel.x, m.vel.z = 0, 0
    end
end

hook_mario_action(ACT_DEDEDE_GORDO, act_dedede_gordo)

ACT_DEDEDE_HAMMER_FLIP = allocate_mario_action(ACT_FLAG_ATTACKING | ACT_FLAG_STATIONARY | ACT_FLAG_THROWING)

function act_dedede_hammer_flip(m)
    if not m then return 0 end
    if (m.input & INPUT_UNKNOWN_10) ~= 0 then return drop_and_set_mario_action(m, ACT_SHOCKWAVE_BOUNCE, 0) end
    if (m.input & INPUT_OFF_FLOOR) ~= 0 then return drop_and_set_mario_action(m, ACT_FREEFALL, 0) end

    if m.actionTimer == 0 then
        if m.actionArg >= 30 then
            queue_rumble_data_mario(m, 10, 80)
            create_sound_spawner(SOUND_GENERAL_BREAK_BOX)
            if m.playerIndex == 0 then
                spawn_sync_object(id_bhvVertStarParticleSpawner, E_MODEL_NONE, m.pos.x + sins(m.faceAngle.y) * 250, m.pos.y + 75, m.pos.z + coss(m.faceAngle.y) * 250, 
                function(o) o.oMoveAngleYaw = m.faceAngle.y end)
            end
        else
            play_sound(SOUND_ACTION_TWIRL, m.marioObj.header.gfx.cameraToObject)
        end
        spawn_sync_object(id_bhvDededeHammer_JJJ, E_MODEL_NONE, m.pos.x + sins(m.faceAngle.y) * 200, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 200, function (o)
            o.parentObj = m.marioObj
            o.oDededeHitEnemy = 0
        end)
        m.actionTimer = 1
    end

    m.vel.x, m.vel.z = 0, 0
    animated_stationary_ground_step(m, CHAR_ANIM_DEDEDE_GORDO_FLIP, ACT_IDLE)
    return 0
end

hook_mario_action(ACT_DEDEDE_HAMMER_FLIP, act_dedede_hammer_flip)

ACT_DEDEDE_HAMMER_UP = allocate_mario_action(ACT_FLAG_STATIONARY)
ACT_DEDEDE_HAMMER_DOWN = allocate_mario_action(ACT_FLAG_ATTACKING | ACT_FLAG_STATIONARY) -- the ACT_FLAG_ATTACKING flag is the reason why they're two actions instead of one.

local function act_dedede_hammer(m, arg)
    if not m then return 0 end
    if (m.input & INPUT_UNKNOWN_10) ~= 0 then return drop_and_set_mario_action(m, ACT_SHOCKWAVE_BOUNCE, 0) end
    if (m.input & INPUT_OFF_FLOOR) ~= 0 then return drop_and_set_mario_action(m, ACT_FREEFALL, 0) end

    m.vel.x, m.vel.z = 0, 0
    local toAnim = arg == 0 and CHAR_ANIM_DEDEDE_HAMMER_UP or CHAR_ANIM_DEDEDE_HAMMER_DOWN
    animated_stationary_ground_step(m, toAnim, ACT_IDLE)

    local frame = m.marioObj.header.gfx.animInfo.animFrame
    if arg == 1 and frame == 2 then
        spawn_sync_object(id_bhvDededeHammer_JJJ, E_MODEL_NONE, m.pos.x + sins(m.faceAngle.y) * 200, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 200, function (o)
            o.parentObj = m.marioObj
            o.oDededeHitEnemy = 0
        end)
        play_sound((m.flags & MARIO_METAL_CAP) ~= 0 and SOUND_GENERAL_WALL_EXPLOSION or SOUND_ACTION_BOUNCE_OFF_OBJECT, m.marioObj.header.gfx.cameraToObject)
        if m.playerIndex == 0 then
            spawn_sync_object(id_bhvHorStarParticleSpawner, E_MODEL_NONE, m.pos.x + sins(m.faceAngle.y) * 200, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 200, nil)
            if (m.flags & MARIO_METAL_CAP) ~= 0 then
                set_camera_shake_from_hit(SHAKE_MED_DAMAGE)

                local fireball = spawn_sync_object(id_bhvDededeBouncingFireball_JJJ, E_MODEL_RED_FLAME, m.pos.x + sins(m.faceAngle.y) * 275, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 275, function (o)
                    o.oMoveAngleYaw = m.marioObj.oMoveAngleYaw
                    o.oBehParams = 1
                end)
                fireball.oHomeX = fireball.oPosX
                fireball.oHomeY = fireball.oPosY
                fireball.oHomeZ = fireball.oPosZ
                local size = 4.25
                obj_scale_xyz(fireball, size, size, size)
                obj_become_tangible(fireball)
                --maskedFireTimer = 0
            end
        end
        queue_rumble_data_mario(m, 5, (m.flags & MARIO_METAL_CAP) ~= 0 and 160 or 80)
    elseif arg == 0 then
        if frame >= 3 and (m.controller.buttonDown & L_TRIG) == 0 then
            set_mario_action(m, ACT_DEDEDE_HAMMER_DOWN, 0)
            gPlayerSyncTable[m.playerIndex].dededeIsHammer_JJJ = false
        end
    end

    return 0
end

function act_dedede_hammer_up(m) return act_dedede_hammer(m, 0) end
function act_dedede_hammer_down(m) return act_dedede_hammer(m, 1) end

hook_mario_action(ACT_DEDEDE_HAMMER_UP, act_dedede_hammer_up)
hook_mario_action(ACT_DEDEDE_HAMMER_DOWN, act_dedede_hammer_down, INT_GROUND_POUND) -- ... also this!

ACT_DEDEDE_HAMMER_AIR = allocate_mario_action(ACT_FLAG_AIR | ACT_FLAG_ATTACKING | ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION)

function act_dedede_hammer_air(m)
    if not m then return 0 end
    local idx = m.playerIndex

    if m.actionState == 0 then
        m.flags = m.flags | MARIO_KICKING
        gPlayerSyncTable[idx].dededeHasAirSpin_JJJ = true
        play_sound(SOUND_ACTION_TWIRL, m.marioObj.header.gfx.cameraToObject)
        m.marioObj.header.gfx.animInfo.animID = -1
        set_character_animation(m, CHAR_ANIM_DEDEDE_HAMMER_AIR)
        m.vel.y = 16
        m.actionState = 1
        spawn_sync_object(id_bhvDededeHammer_JJJ, E_MODEL_NONE, m.pos.x + sins(m.faceAngle.y) * 200, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 200, function (o)
            o.parentObj = m.marioObj
            o.oDededeHitEnemy = 1
        end)
    elseif is_anim_at_end(m) ~= 0 then
        return set_mario_action(m, ACT_FREEFALL, 0)
    end

    update_air_without_turn(m)
    local switchCase = perform_air_step(m, 0)
    if switchCase == AIR_STEP_LANDED then
        if check_fall_damage_or_get_stuck(m, ACT_HARD_BACKWARD_GROUND_KB) then
            set_mario_action(m, ACT_FREEFALL_LAND, 0)
        end
    end

    return 0
end

hook_mario_action(ACT_DEDEDE_HAMMER_AIR, {every_frame = act_dedede_hammer_air, gravity = function (m)
	m.vel.y = m.vel.y - 4
	if m.vel.y < -75 then
		m.vel.y = -75
	end
end}, INT_FAST_ATTACK_OR_SHELL)

