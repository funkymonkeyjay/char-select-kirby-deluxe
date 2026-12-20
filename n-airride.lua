ACT_KIRBY_AIRRIDE = allocate_mario_action(ACT_FLAG_MOVING | ACT_FLAG_RIDING_SHELL | ACT_FLAG_ATTACKING | ACT_FLAG_WATER_OR_TEXT)

local gWaterSurfacePseudoFloor = {
    type = SURFACE_VERY_SLIPPERY,
    flags = 0,
    room = 0,
    force = 0,
    lowerY = 0,
    upperY = 0,
    vertex1 = {0, 0, 0},
    vertex2 = {0, 0, 0},
    vertex3 = {0, 0, 0},
    prevVertex1 = {0, 0, 0},
    prevVertex2 = {0, 0, 0},
    prevVertex3 = {0, 0, 0},
    normal = {0, 1, 0},
    originOffset = 0,
    modifiedTimestamp = 0,
    object = nil, 
}

--local DEACCELERATION_SPEED = 8
local function update_airride_speed(m, arg)
    --if not arg or arg == 0 or arg == 2 then
        if not (m and m.floor) then return end

        if m.floorHeight < m.waterLevel then
            m.floorHeight = m.waterLevel
            --m.floor = gWaterSurfacePseudoFloor
            --m.floor.originOffset = m.waterLevel 
        end

        local maxTargetSpeed
        if m.floor and m.floor.type == SURFACE_SLOW then
            maxTargetSpeed = 48 * 2
        else
            maxTargetSpeed = 64 * 2
        end

        --local targetSpeed = m.intendedMag * 2.0
        --local targetSpeed = 64
        --if targetSpeed > maxTargetSpeed then
            --targetSpeed = maxTargetSpeed
        --end
        --if targetSpeed < 24.0 then
            --targetSpeed = 24.0
        --end

        if m.forwardVel <= 0.0 then
            m.forwardVel = m.forwardVel + 1.1
        --elseif m.forwardVel <= targetSpeed then
        elseif m.forwardVel <= maxTargetSpeed then
            m.forwardVel = m.forwardVel + 1.1 - m.forwardVel / 58
        elseif m.floor and m.floor.normal.y >= 0.95 then
            m.forwardVel = m.forwardVel - 1
        end

        if m.forwardVel > 128 then
            m.forwardVel = 128
        end

        --if arg ~= 2 then m.faceAngle.z = m.intendedYaw - approach_s32(m.intendedYaw - m.faceAngle.z, 0, 0x800, 0x800) end
        m.faceAngle.z = m.intendedYaw - approach_s32(m.intendedYaw - m.faceAngle.z, 0, 0x800, 0x800)
    --else
        --m.forwardVel = approach_s32(m.forwardVel, 0, DEACCELERATION_SPEED, -DEACCELERATION_SPEED)
    --end
    apply_slope_accel(m)
end

local sRollValue = 0
local function tilt_body_airride(m)
    --tilt_body_ground_shell(m, 0)
    if m.intendedMag > 0 then
        m.faceAngle.y = approach_s16_symmetric(m.faceAngle.y, m.intendedYaw, 0x300)
        local dirAngle = (m.controller.stickX / 64) * 0x1000
        sRollValue = approach_s16_symmetric(sRollValue, dirAngle, 0x300)
        m.marioObj.header.gfx.angle.z = sRollValue
    else
        sRollValue = 0
    end
end

local sPrevStickInput = 0
local sPrevStickCount = 0
local sStickFlipTimer = 0

local STICK_FLIP_COUNT = 3
local STICK_MAX_TIMER = 12
local SLOWDOWN_SPEED_ADOWN = 0.1
local TURN_SPEED_ADOWN = 0x750

function act_kirby_airride(m)
    m.flags = m.flags | MARIO_KICKING

    if (gLevelValues.fixInvalidShellRides and (m.riddenObj == nil or m.riddenObj.oInteractType ~= INTERACT_KOOPA_SHELL)) then
        return set_mario_action(m, ACT_IDLE, 0)
    end

    --m.actionTimer = m.actionTimer + 1

    local currStickInput = math.round(m.controller.stickX / 64)
    if m.actionTimer == 0 then
        sPrevStickInput = currStickInput
        m.actionTimer = 1
    end

    if m.playerIndex == 0 then
        set_camera_mode(m.area.camera, CAMERA_MODE_BEHIND_MARIO, 1)
        gLakituState.mode = CAMERA_MODE_BEHIND_MARIO
    end

    if sStickFlipTimer > 0 then
        sStickFlipTimer = sStickFlipTimer - 1
        if sStickFlipTimer <= 0 then
            sPrevStickInput = 0
            sPrevStickCount = 0
            sStickFlipTimer = 0
        end
    end

    local stickFlippedCond = currStickInput ~= sPrevStickInput
    if currStickInput ~= 0 then
        if stickFlippedCond then
            if sStickFlipTimer == 0 then sStickFlipTimer = STICK_MAX_TIMER end
            sPrevStickCount = sPrevStickCount + 1
            if sPrevStickCount >= STICK_FLIP_COUNT then
                sPrevStickInput = 0
                sPrevStickCount = 0
                sStickFlipTimer = 0
                sRollValue = 0
                return set_mario_action(m, ACT_KIRBY_AIRRIDE_SPIN, 0)
            end
        end
        sPrevStickInput = currStickInput
    end

    if (m.input & INPUT_Z_PRESSED) ~= 0 then
        mario_stop_riding_object(m)
        set_mario_action(m, ACT_IDLE, 0)
    end

    set_mario_animation(m, CHAR_ANIM_A_POSE)
    update_airride_speed(m)

    local slope = find_floor_slope(m, 0)
    local stepResult = perform_ground_step(m)
    local newSlope = find_floor_slope(m, 0)
    if stepResult == GROUND_STEP_LEFT_GROUND or (slope > 0 and slope ~= newSlope and m.forwardVel >= 64 and m.floorHeight > m.waterLevel) then
        m.faceAngle.y = m.twirlYaw

        m.vel.y = m.forwardVel * sins(slope)
        m.forwardVel = m.forwardVel * coss(slope)

        sPrevStickInput = 0
        sPrevStickCount = 0
        sStickFlipTimer = 0
        set_mario_action(m, ACT_KIRBY_AIRRIDE_AIR, 0)
    elseif stepResult == GROUND_STEP_HIT_WALL then
        mario_stop_riding_object(m)
        local sound = (m.flags & MARIO_METAL_CAP) ~= 0 and SOUND_ACTION_METAL_BONK or SOUND_ACTION_BONK
        play_sound(sound, m.marioObj.header.gfx.cameraToObject)
        m.particleFlags = m.particleFlags | PARTICLE_VERTICAL_STAR

        sPrevStickInput = 0
        sPrevStickCount = 0
        sStickFlipTimer = 0
        sRollValue = 0
        set_mario_action(m, ACT_BACKWARD_GROUND_KB, 0)
    end

    local isHold = (m.input & INPUT_A_DOWN) ~= 0
    if isHold then
        m.forwardVel = math.lerp(m.forwardVel, 0, SLOWDOWN_SPEED_ADOWN)
        if m.intendedMag > 0 then m.twirlYaw = approach_s16_symmetric(m.twirlYaw, m.intendedYaw, TURN_SPEED_ADOWN) end
        m.marioObj.header.gfx.angle.y = m.twirlYaw
        m.actionTimer = m.actionTimer + 1
        m.actionState = 1
    elseif m.actionState == 1 then
        if m.actionTimer >= 9 then
            play_sound(SOUND_GENERAL_GRAND_STAR_JUMP, m.marioObj.header.gfx.cameraToObject)
            m.particleFlags = m.particleFlags | PARTICLE_VERTICAL_STAR
            m.forwardVel = 96
        end
        m.marioObj.header.gfx.angle.y = m.twirlYaw
        m.faceAngle.y = m.twirlYaw
        m.actionState = 0
        m.actionTimer = 1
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

local sPitchValue = 0
function act_kirby_airride_air(m)
    --play_mario_sound(m, SOUND_ACTION_TERRAIN_JUMP, 0)
    --set_character_animation(m, CHAR_ANIM_JUMP_RIDING_SHELL)
    m.flags = m.flags | MARIO_KICKING

    m.actionTimer = m.actionTimer + 1
    update_air_with_turn(m)

    if m.actionTimer >= 15 and (m.input & INPUT_A_DOWN) == 0 then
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

        m.vel.y = (m.forwardVel * sins(m.faceAngle.x)) - 4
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
        sPitchValue = 0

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
    sRollValue = approach_s16_symmetric(sRollValue, dirRollAngle, 0x400)
    m.marioObj.header.gfx.angle.z = sRollValue

    local dirPitchAngle = (m.controller.stickY / 64) * 0x1500
    sPitchValue = approach_s16_symmetric(sPitchValue, dirPitchAngle, 0x200)
    m.marioObj.header.gfx.angle.x = sPitchValue
end

hook_mario_action(ACT_KIRBY_AIRRIDE_AIR, {every_frame = act_kirby_airride_air, gravity = function (m)
    if (m.input & INPUT_A_DOWN) ~= 0 and m.actionTimer >= 15 then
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

    m.actionTimer = m.actionTimer + 1
    if m.actionTimer > 15 then
        return set_mario_action(m, ACT_KIRBY_AIRRIDE_AIR, 0)
    end

    set_mario_animation(m, CHAR_ANIM_A_POSE)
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
        mario_stop_riding_object(m)
        local sound = (m.flags & MARIO_METAL_CAP) ~= 0 and SOUND_ACTION_METAL_BONK or SOUND_ACTION_BONK
        play_sound(sound, m.marioObj.header.gfx.cameraToObject)
        m.particleFlags = m.particleFlags | PARTICLE_VERTICAL_STAR
        set_mario_action(m, ACT_BACKWARD_GROUND_KB, 0)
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

-- KOOPA SHELL OBJECT EDIT
id_bhvKoopaShell = hook_behavior(id_bhvKoopaShell, OBJ_LIST_LEVEL, false, nil, function (o)
    if o.heldByPlayerIndex < MAX_PLAYERS and o.oAction == 1 then
        local m = gMarioStates[o.heldByPlayerIndex]
        if not m then return end
        local currChar = charSelect.character_get_current_number(m.playerIndex)
        if currChar == kirbyCharID or currChar == dededeCharID then
            if m.action == ACT_KIRBY_AIRRIDE_AIR then
                obj_copy_angle(o, m.marioObj)
            else
                o.oFaceAnglePitch, o.oFaceAngleRoll = 0, 0
                o.oMoveAnglePitch, o.oMoveAngleRoll = 0, 0
            end
        end
    end
end, "bhvKoopaShell")