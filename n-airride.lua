ACT_KIRBY_AIRRIDE = allocate_mario_action(ACT_FLAG_MOVING | ACT_FLAG_RIDING_SHELL | ACT_FLAG_ATTACKING | ACT_FLAG_WATER_OR_TEXT)

local function update_airride_speed(m, arg)
    if not (m and m.floor) then return end

    if m.floorHeight < m.waterLevel then m.floorHeight = m.waterLevel end

    local maxTargetSpeed
    if m.floor and m.floor.type == SURFACE_SLOW then
        maxTargetSpeed = 96
    else
        maxTargetSpeed = 128
    end

    if m.forwardVel <= 0.0 then
        m.forwardVel = m.forwardVel + 1.1
    elseif m.forwardVel <= maxTargetSpeed then
        m.forwardVel = m.forwardVel + 1.1 - m.forwardVel / 58
    --elseif m.floor and m.floor.normal.y >= 0.95 then
        --m.forwardVel = m.forwardVel - 1
    end

    if m.forwardVel > 128 then
        m.forwardVel = 128
    end

    m.faceAngle.z = m.intendedYaw - approach_s32(m.intendedYaw - m.faceAngle.z, 0, 0x800, 0x800)
    apply_slope_accel(m)
end

-- TODO: make these gExtraStates table.

local gStateExtras = {}
for i = 0, MAX_PLAYERS - 1 do
    gStateExtras[i] = {}
    local e = gStateExtras[i]
    e.rollValue = 0
    e.pitchValue = 0
    e.prevStickInput = 0
    e.prevStickCount = 0
    e.stickFlipTimer = 0
end

local function tilt_body_airride(m)
    local e = gStateExtras[m.playerIndex]
    --if m.intendedMag > 0 and m.controller.stickY > -16 then
    if m.intendedMag > 0 then
        m.faceAngle.y = approach_s16_symmetric(m.faceAngle.y, m.intendedYaw, 0x300)
        local dirAngle = (m.controller.stickX / 64) * 0x875
        e.rollValue = approach_s16_symmetric(e.rollValue, dirAngle, 0x300)
        m.marioObj.header.gfx.angle.z = e.rollValue
    else
        e.rollValue = 0
    end
end

local STICK_FLIP_COUNT = 2
local STICK_MAX_TIMER = 8
local SLOWDOWN_SPEED_ADOWN = 0.1
local TURN_SPEED_ADOWN = 0x750

function act_kirby_airride(m)
    local e = gStateExtras[m.playerIndex]
    m.flags = m.flags | MARIO_KICKING

    if (gLevelValues.fixInvalidShellRides and (m.riddenObj == nil or m.riddenObj.oInteractType ~= INTERACT_KOOPA_SHELL)) then
        return set_mario_action(m, ACT_IDLE, 0)
    end

    local currStickInput = math.round(m.controller.stickX / 64)
    if m.actionTimer == 0 then
        e.prevStickInput = currStickInput
        m.actionTimer = 1
    end

    if m.playerIndex == 0 then
        set_camera_mode(m.area.camera, CAMERA_MODE_BEHIND_MARIO, 1)
        gLakituState.mode = CAMERA_MODE_BEHIND_MARIO
    end

    if e.stickFlipTimer > 0 then
        e.stickFlipTimer = e.stickFlipTimer - 1
        if e.stickFlipTimer <= 0 then
            e.prevStickInput = 0
            e.prevStickCount = 0
            e.stickFlipTimer = 0
        end
    end

    local stickFlippedCond = currStickInput ~= e.prevStickInput
    if currStickInput ~= 0 then
        if stickFlippedCond then
            if e.stickFlipTimer == 0 then e.stickFlipTimer = STICK_MAX_TIMER end
            e.prevStickCount = e.prevStickCount + 1
            if e.prevStickCount >= STICK_FLIP_COUNT then
                e.prevStickInput = 0
                e.prevStickCount = 0
                e.stickFlipTimer = 0
                e.rollValue = 0
                return set_mario_action(m, ACT_KIRBY_AIRRIDE_SPIN, 0)
            end
        end
        e.prevStickInput = currStickInput
    end

    if (m.input & INPUT_Z_PRESSED) ~= 0 then
        mario_stop_riding_object(m)
        gPlayerSyncTable[m.playerIndex].kirbyDodgeStick = true
        play_kirby_sound(KIRBY_SOUND_REMOVE, m.pos, 0.75)
        m.particleFlags = m.particleFlags | PARTICLE_SPARKLES
        for i = 1, 10 do
            spawn_non_sync_object(id_bhvBreakBoxTriangle, E_MODEL_SPARKLES, m.pos.x, m.pos.y, m.pos.z, function (o) 
                o.oAnimState = 3
                o.oPosY = o.oPosY + 50
                o.oMoveAngleYaw = random_u16()
                o.oFaceAngleYaw = o.oMoveAngleYaw
                o.oFaceAnglePitch = random_u16()
                o.oVelY = random_f32_around_zero(20)
                o.oAngleVelPitch = 0x80 * (random_float() + 50)
                o.oForwardVel = 10
                obj_scale(o, 0.75)
            end)
        end
        return set_mario_action(m, ACT_CROUCH_SLIDE, 0)
    end

    --[[
    if (m.input & INPUT_A_DOWN) ~= 0 and m.controller.stickY < 0 and math.abs(m.controller.stickX) < 15 and m.actionState == 0 then
        mario_stop_riding_object(m)
        m.forwardVel = -20
        m.vel.y = 40
        play_character_sound(m, CHAR_SOUND_YAH_WAH_HOO)
        return set_mario_action(m, ACT_FREEFALL, 0)
    end
    ]]

    set_mario_animation(m, m.actionState == 0 and CHAR_ANIM_KIRBY_AIRRIDE_IDLE or CHAR_ANIM_KIRBY_AIRRIDE_CHARGE)
    update_airride_speed(m)

    local slope = find_floor_slope(m, 0)
    local stepResult = perform_ground_step(m)
    local newSlope = find_floor_slope(m, 0)
    if stepResult == GROUND_STEP_LEFT_GROUND or (slope > 0 and slope > newSlope and m.forwardVel >= 64 and m.floorHeight > m.waterLevel) then
        m.faceAngle.y = m.twirlYaw

        m.vel.y = m.forwardVel * sins(slope)
        m.forwardVel = m.forwardVel * coss(slope)

        e.prevStickInput = 0
        e.prevStickCount = 0
        e.stickFlipTimer = 0
        set_mario_action(m, ACT_KIRBY_AIRRIDE_AIR, 0)
    elseif stepResult == GROUND_STEP_HIT_WALL then
        --mario_stop_riding_object(m)
        m.forwardVel = -m.forwardVel / 2
        --local sound = (m.flags & MARIO_METAL_CAP) ~= 0 and SOUND_ACTION_METAL_BONK or SOUND_ACTION_BONK
        --play_sound(sound, m.marioObj.header.gfx.cameraToObject)
        --m.particleFlags = m.particleFlags | PARTICLE_VERTICAL_STAR

        e.prevStickInput = 0
        e.prevStickCount = 0
        e.stickFlipTimer = 0
        e.rollValue = 0
        --set_mario_action(m, ACT_BACKWARD_GROUND_KB, 0)
    end

    local isHold = (m.input & INPUT_A_DOWN) ~= 0 or (m.controller.buttonDown & B_BUTTON) ~= 0
    if isHold then
        if m.actionState == 0 then play_sound(SOUND_ACTION_INTRO_UNK45E, m.marioObj.header.gfx.cameraToObject) end
        m.forwardVel = math.lerp(m.forwardVel, 0, SLOWDOWN_SPEED_ADOWN)
        if m.intendedMag > 0 then m.twirlYaw = approach_s16_symmetric(m.twirlYaw, m.intendedYaw, TURN_SPEED_ADOWN) end
        m.marioObj.header.gfx.angle.y = m.twirlYaw
        m.actionTimer = m.actionTimer + 1
        m.actionState = 1
        queue_rumble_data_mario(m, 1, 1)
    elseif m.actionState == 1 then
        if m.actionTimer >= 9 then
            play_sound(SOUND_GENERAL_CASTLE_TRAP_OPEN, m.marioObj.header.gfx.cameraToObject)
            m.particleFlags = m.particleFlags | PARTICLE_VERTICAL_STAR
            m.forwardVel = 96
        end
        m.marioObj.header.gfx.angle.y = m.twirlYaw
        m.faceAngle.y = m.twirlYaw
        m.actionState = 0
        m.actionTimer = 1
        queue_rumble_data_mario(m, 10, 35)
    else
        m.twirlYaw = m.faceAngle.y
    end

    if m.actionState == 0 then tilt_body_airride(m) end
    if m.floor.type == SURFACE_BURNING then
        play_sound(SOUND_MOVING_RIDING_SHELL_LAVA, m.marioObj.header.gfx.cameraToObject)
    else
        play_sound(SOUND_AIR_PEACH_TWINKLE, m.marioObj.header.gfx.cameraToObject)
    end

    adjust_sound_for_speed(m)
end

hook_mario_action(ACT_KIRBY_AIRRIDE, act_kirby_airride)

ACT_KIRBY_AIRRIDE_AIR = allocate_mario_action(ACT_FLAG_AIR | ACT_FLAG_RIDING_SHELL | ACT_FLAG_ATTACKING)

function act_kirby_airride_air(m)
    local e = gStateExtras[m.playerIndex]

    set_mario_animation(m, CHAR_ANIM_KIRBY_AIRRIDE_GLIDE)
    m.flags = m.flags | MARIO_KICKING

    m.actionTimer = m.actionTimer + 1
    update_air_with_turn(m)

    local isHold = (m.input & INPUT_A_DOWN) ~= 0 or (m.controller.buttonDown & B_BUTTON) ~= 0
    if m.actionTimer >= 15 and not isHold then
        update_flying_pitch(m)

        m.forwardVel = m.forwardVel - (2 * (m.faceAngle.x / 0x4000) + 0.1)
        m.forwardVel = m.forwardVel - (0.5 * (1 - coss(m.angleVel.y)))
        m.forwardVel = math.max(m.forwardVel, 0)

        if m.forwardVel > 16 then
            m.faceAngle.x = m.faceAngle.x + (m.forwardVel - 32) * 6
        elseif m.forwardVel > 4 then
            m.faceAngle.x = m.faceAngle.x + (m.forwardVel - 32) * 10
        else
            m.faceAngle.x = m.faceAngle.x - 0x400
        end

        m.faceAngle.x = m.faceAngle.x + m.angleVel.x
        m.faceAngle.x = clamp(m.faceAngle.x, -0x2AAA, 0x2AAA)

        m.vel.y = approach_f32_symmetric(m.vel.y, (m.forwardVel * sins(m.faceAngle.x)) - 4, 2)
    else
        m.faceAngle.x = m.angleVel.x
    end

    local hasChanged = false
    local stepResult = perform_air_step(m, 0)
    if stepResult == AIR_STEP_LANDED then
        if m.vel.y == -90 then
            play_mario_landing_sound(m, SOUND_ACTION_TERRAIN_HEAVY_LANDING)
            m.particleFlags = m.particleFlags | PARTICLE_HORIZONTAL_STAR
        end
        e.pitchValue = 0

        m.faceAngle.y = m.marioObj.header.gfx.angle.y
        m.twirlYaw = m.faceAngle.y
        hasChanged = true

        set_mario_action(m, ACT_KIRBY_AIRRIDE, 0)
    elseif stepResult == AIR_STEP_HIT_WALL then
        mario_set_forward_vel(m, 0)
    elseif stepResult == AIR_STEP_HIT_LAVA_WALL then
        lava_boost_on_wall(m)
    end

    if hasChanged then return end

    local dirRollAngle = (m.controller.stickX / 64) * 0x2000
    e.rollValue = approach_s16_symmetric(e.rollValue, dirRollAngle, 0x400)
    m.marioObj.header.gfx.angle.z = e.rollValue

    local dirPitchAngle = (m.controller.stickY / 64) * 0x1500
    e.pitchValue = approach_s16_symmetric(e.pitchValue, dirPitchAngle, 0x200)
    m.marioObj.header.gfx.angle.x = e.pitchValue
end

hook_mario_action(ACT_KIRBY_AIRRIDE_AIR, {every_frame = act_kirby_airride_air, gravity = function (m)
    local isHold = (m.input & INPUT_A_DOWN) ~= 0 or (m.controller.buttonDown & B_BUTTON) ~= 0
    if isHold and m.actionTimer >= 15 then
        m.vel.y = -90
    else
        m.vel.y = m.vel.y - 2
        if m.vel.y < -75 / 2 then
            m.vel.y = -75 / 2
        end
    end
end})

ACT_KIRBY_AIRRIDE_SPIN = allocate_mario_action(ACT_FLAG_STATIONARY | ACT_FLAG_RIDING_SHELL | ACT_FLAG_WATER_OR_TEXT | ACT_FLAG_ATTACKING)

function act_kirby_airride_spin(m)
    if m.actionTimer == 0 then
        m.twirlYaw = m.marioObj.header.gfx.angle.y
        spawn_sync_object(id_bhvDededeHammer_JJJ, E_MODEL_NONE, m.pos.x + sins(m.faceAngle.y) * 200, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 200, function (o)
            o.parentObj = m.marioObj
            o.oDededeHitEnemy = 2
        end)
    end

    queue_rumble_data_mario(m, 1, 1)

    m.actionTimer = m.actionTimer + 1
    if m.actionTimer > 15 then
        return set_mario_action(m, ACT_KIRBY_AIRRIDE_AIR, 0)
    end

    set_mario_animation(m, CHAR_ANIM_KIRBY_AIRRIDE_SPIN) -- SINGLE FRAME ANIM SPIN
    update_airride_speed(m)

    local slope = find_floor_slope(m, 0)
    local stepResult = perform_ground_step(m)
    if stepResult == GROUND_STEP_LEFT_GROUND then
        if slope > 0 then
            m.vel.y = m.forwardVel * sins(slope)
            m.forwardVel = m.forwardVel * coss(slope)
        end
        set_mario_action(m, ACT_KIRBY_AIRRIDE_AIR, 0)
    elseif stepResult == GROUND_STEP_HIT_WALL then
        m.forwardVel = -m.forwardVel / 2
    end

    m.twirlYaw = m.twirlYaw + 0x4000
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

    adjust_sound_for_speed(m)
end

hook_mario_action(ACT_KIRBY_AIRRIDE_SPIN, act_kirby_airride_spin)

-- KOOPA SHELL OBJECT EDIT; CHANGES MODEL + ANGLE WHEN GLIDING
E_MODEL_AIR_RIDE = smlua_model_util_get_id("air_ride_star_geo")
id_bhvKoopaShell = hook_behavior(id_bhvKoopaShell, OBJ_LIST_LEVEL, false, nil, function (o)
    if o.heldByPlayerIndex < MAX_PLAYERS and o.oAction == 1 then
        local m = gMarioStates[o.heldByPlayerIndex]
        if not m then return end
        local currChar = charSelect.character_get_current_number(m.playerIndex)
        if (currChar == kirbyCharID or currChar == dededeCharID) and gGlobalSyncTable.kirbyCanAirRide and not is_moveset_off() then
            if obj_get_model_id_extended(o) ~= E_MODEL_AIR_RIDE then
                spawn_non_sync_object(id_bhvMistCircParticleSpawner, E_MODEL_NONE, m.pos.x, m.pos.y, m.pos.z, nil)

                play_kirby_sound(KIRBY_SOUND_COPY, m.pos, 1)
                m.particleFlags = m.particleFlags | PARTICLE_SPARKLES
                for i = 1, 10 do
                    spawn_non_sync_object(id_bhvBreakBoxTriangle, E_MODEL_SPARKLES, m.pos.x, m.pos.y, m.pos.z, function (o) 
                        o.oAnimState = 3
                        o.oPosY = o.oPosY + 50
                        o.oMoveAngleYaw = random_u16()
                        o.oFaceAngleYaw = o.oMoveAngleYaw
                        o.oFaceAnglePitch = random_u16()
                        o.oVelY = random_f32_around_zero(20)
                        o.oAngleVelPitch = 0x80 * (random_float() + 50)
                        o.oForwardVel = 10
                        obj_scale(o, 0.75)
                    end)
                end

                obj_set_model_extended(o, E_MODEL_AIR_RIDE)
                --play_character_sound(m, CHAR_SOUND_HERE_WE_GO)
            end
            if m.action == ACT_KIRBY_AIRRIDE_AIR then
                obj_copy_angle(o, m.marioObj)
            else
                o.oFaceAnglePitch, o.oFaceAngleRoll = 0, 0
                o.oMoveAnglePitch, o.oMoveAngleRoll = 0, 0
            end
        end
    end
end, "bhvKoopaShell")