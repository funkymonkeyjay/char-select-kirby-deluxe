if incompatibilityCond then return 0 end

-- AIRBORNE ACTS

ACT_KIRBY_SLIDE = allocate_mario_action(ACT_FLAG_AIR | ACT_FLAG_ATTACKING | ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION)

function act_kirby_slide(m)
	local idx = m.playerIndex
	local currChar = charSelect.character_get_current_number(idx)

	if m.actionState == 0 and m.actionTimer == 0 then
		set_mario_animation(m, MARIO_ANIM_SLIDE_KICK)
	end

	m.actionTimer = m.actionTimer + 1
	if m.actionTimer > 30 and m.pos.y - m.floorHeight > 250.0 then
		return set_mario_action(m, ACT_FREEFALL, 2)
	end

	update_air_with_turn(m)
	--update_air_without_turn(m)
	
	local stepCase = perform_air_step(m, 0)
	if stepCase == AIR_STEP_NONE then
		if m.actionState == 0 then
			m.marioObj.header.gfx.angle.x = atan2s(m.forwardVel, -m.vel.y)
			if m.marioObj.header.gfx.angle.x > 0x1800 then
				m.marioObj.header.gfx.angle.x = 0x1800
			end
		end
	elseif stepCase == AIR_STEP_LANDED then
		set_mario_action(m, ACT_SLIDE_KICK_SLIDE, 0)
		play_mario_landing_sound(m, SOUND_ACTION_TERRAIN_LANDING)
	elseif stepCase == AIR_STEP_HIT_LAVA_WALL then
		lava_boost_on_wall(m)
	end

	return false
end

hook_mario_action(ACT_KIRBY_SLIDE, {every_frame = act_kirby_slide, gravity = function (m) 
	m.vel.y = m.vel.y - 4
	if m.vel.y < -75 then
		m.vel.y = -75
	end
end})

local function s16(num)
    num = math.floor(num) & 0xFFFF
    if num >= 32768 then return num - 65536 end
    return num
end

PUFF_TIMER_LIMIT = 250 -- Global constant for allowed puff time.

local function puffHazardSurface(m, type) -- Hacky bugfix for quicksand death on air actions.
	if m.playerIndex ~= 0 then return end
	local currChar = charSelect.character_get_current_number()
	--if (type == HAZARD_TYPE_QUICKSAND or type == SURFACE_INSTANT_QUICKSAND or type == SURFACE_DEEP_QUICKSAND) and m.action == ACT_KIRBY_PUFF and m.pos.y ~= m.floorHeight then
	if (type == HAZARD_TYPE_QUICKSAND or type == SURFACE_INSTANT_QUICKSAND or type == SURFACE_DEEP_QUICKSAND)
	and (m.action == ACT_KIRBY_PUFF or m.action == ACT_KIRBY_SLIDE or m.action == ACT_KIRBY_POWERUP or m.action == ACT_KIRBY_JUMBO_STAR
	  or m.action == ACT_KIRBY_JUMBO_STAR or m.action == ACT_KIRBY_HURT_FORWARD or m.action == ACT_KIRBY_HURT_BACKWARD or m.action == ACT_KIRBY_HURT_LAVA
	  or m.action == ACT_DEDEDE_JUMP or m.action == ACT_DEDEDE_HAMMER_AIR or m.action == ACT_KIRBY_DODGE)
	and m.pos.y ~= m.floorHeight then
		return false
	end
	if type == HAZARD_TYPE_LAVA_FLOOR and (currChar == kirbyCharID or currChar == dededeCharID) then
		if (m.action == ACT_KIRBY_HURT_BACKWARD or m.action == ACT_KIRBY_HURT_FORWARD or m.action == ACT_KIRBY_HURT_LAVA) or ((currChar == kirbyCharID or currChar == dededeCharID) and not isMovesetOff() and m.invincTimer > 0) then
			return false
		elseif m.invincTimer <= 0 then
			m.hurtCounter = m.hurtCounter + 12
			set_mario_action(m, ACT_KIRBY_HURT_LAVA, 0)
			return false
		end
	end
end
hook_event(HOOK_ALLOW_HAZARD_SURFACE, puffHazardSurface)

ACT_KIRBY_PUFF = allocate_mario_action(ACT_FLAG_AIR | ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION | ACT_FLAG_CONTROL_JUMP_HEIGHT)
function act_kirby_puff(m)
	local idx = m.playerIndex
	local VELOCITY_AMPLITUDE = 20

	gPlayerSyncTable[idx].kirbyHasPuffed_JJJ = true
	--if idx == 0 then
		--gPlayerSyncTable[idx].kirbyPuffTimer_JJJ = gPlayerSyncTable[idx].kirbyPuffTimer_JJJ + 1
	--end
	if m.actionTimer == 0 then
		m.actionTimer = gPlayerSyncTable[idx].kirbyPuffTimer_JJJ
	end
	local currChar = charSelect.character_get_current_number(idx)
	m.actionTimer = m.actionTimer + ((currChar == dededeCharID or (m.flags & MARIO_METAL_CAP) ~= 0) and 2 or 1)
	--local kirbyIsTired = gPlayerSyncTable[idx].kirbyPuffTimer_JJJ > PUFF_TIMER_LIMIT
	local kirbyIsTired = m.actionTimer > PUFF_TIMER_LIMIT
	
	if kirbyIsTired then
		--if gPlayerSyncTable[idx].kirbyPuffTimer_JJJ % 13 == 0 then -- Spawns Particles.
		local charDist = charSelect.character_get_current_number(idx) == kirbyCharID and 48 or 150
		if m.actionTimer % 13 == 0 then -- Spawns Particles.
			for i = 0, 2 do
				spawn_non_sync_object(id_bhvWhitePuff1, E_MODEL_WHITE_PARTICLE_SMALL, m.pos.x, m.pos.y + charDist, m.pos.z, function(o)
					o.oVelY = 12 + 12 * random_float()
					o.oForwardVel = 12 + 12 * random_float()
					o.oMoveAngleYaw = random_u16()
				end)
			end
		end
	end
	
	--if (m.input & INPUT_B_PRESSED) ~= 0 or (kirbyIsTired and (m.pos.y < m.floorHeight + 25 or gPlayerSyncTable[idx].kirbyPuffTimer_JJJ > 450)) then
	if (m.input & INPUT_B_PRESSED) ~= 0 or (kirbyIsTired and (m.pos.y < m.floorHeight + 25 or m.actionTimer > 450)) then
		--if not gGlobalSyncTable.kirbyInfinitePuff and idx == 0 then
			--gPlayerSyncTable[idx].kirbyPuffTimer_JJJ = gPlayerSyncTable[idx].kirbyPuffTimer_JJJ + 25
			m.actionTimer = m.actionTimer + 50
		--end
		gPlayerSyncTable[idx].kirbyPuffTimer_JJJ = m.actionTimer
		set_mario_action(m, ACT_JUMP_KICK, 0)
		m.vel.y = 24
		return
	end
	
	if m.pos.y == m.floorHeight and m.floor.type == HAZARD_TYPE_LAVA_FLOOR then
		if (m.flags & MARIO_METAL_CAP) == 0 then m.hurtCounter = m.hurtCounter + 12 end
		drop_and_set_mario_action(m, ACT_KIRBY_HURT_LAVA, 0)
		return
	end
	
	if (m.input & INPUT_Z_PRESSED) ~= 0 then
		gPlayerSyncTable[idx].kirbyPuffTimer_JJJ = 0
		return set_mario_action(m, ACT_GROUND_POUND, 0)
    end

	if m.marioObj.header.gfx.animInfo.animID == CHAR_ANIM_KIRBY_PUFF_RISE and is_anim_at_end(m) == 1 then
		set_mario_animation(m, CHAR_ANIM_KIRBY_PUFF_FALL)
	end

	local pressedButton = (m.input & INPUT_A_PRESSED) ~= 0
	if (m.controller.buttonDown & A_BUTTON) ~= 0 or pressedButton then
		if is_anim_at_end(m) == 1 or pressedButton then
			play_character_sound(m, CHAR_SOUND_HOOHOO)
			set_mario_animation(m, CHAR_ANIM_KIRBY_PUFF_RISE)
			if not kirbyIsTired then
				local truePuffPower
				--if gGlobalSyncTable.kirbyInfinitePuff and idx == 0 then
					--truePuffPower = 1
				--else
					local ceilingValue = gPlayerSyncTable[idx].kirbyPuffCeiling_JJJ + 600
					local puffPosition = ceilingValue - m.pos.y
					local puffPosMax = math.max(puffPosition, 0)
					
					local puffPower = puffPosMax / 1100
					
					local maxClamp = math.max(puffPower, 0)
					truePuffPower = math.min(maxClamp, 1)
				--end
				
				m.vel.y = VELOCITY_AMPLITUDE * truePuffPower
			end
		end
	end
	
	if gPlayerSyncTable[idx].kirbyHasMovedStick_JJJ then
		m.forwardVel = math.lerp(m.forwardVel, 0, 0.0625)
	else
		m.forwardVel = gPlayerSyncTable[idx].kirbyForwardVel
		gPlayerSyncTable[idx].kirbyHasMovedStick_JJJ = m.intendedMag ~= 0
	end
	
	update_air_without_turn(m)
	
	local stepCase = perform_air_step(m, AIR_STEP_CHECK_LEDGE_GRAB | AIR_STEP_CHECK_HANG)
	m.faceAngle.y = m.intendedYaw - approach_s32(s16(m.intendedYaw - m.faceAngle.y), 0, 0x400, 0x400)
	
	if stepCase == AIR_STEP_GRABBED_LEDGE then
        drop_and_set_mario_action(m, ACT_LEDGE_GRAB, 0)
	elseif stepCase == AIR_STEP_GRABBED_CEILING then
        set_mario_action(m, ACT_START_HANGING, 0)
	end
	
	local waterCond = m.waterLevel and m.pos.y < (m.waterLevel - 30)
	if waterCond or (m.pos.y == m.floorHeight and not kirbyIsTired) then
		--gPlayerSyncTable[idx].kirbyPuffTimer_JJJ = 0
		m.actionTimer = 0
		if waterCond then
			m.vel.y = 5
		end
	end
	
	return 0
end

hook_mario_action(ACT_KIRBY_PUFF, {every_frame = act_kirby_puff, gravity = function (m) 
	m.vel.y = m.vel.y - 1
	if m.vel.y < -15 then
		m.vel.y = -15
	end
end})

-- WATER ACTION!
ACT_KIRBY_SWIM = allocate_mario_action(ACT_GROUP_SUBMERGED | ACT_FLAG_SWIMMING | ACT_FLAG_WATER_OR_TEXT | ACT_FLAG_MOVING | ACT_FLAG_SWIMMING_OR_FLYING | ACT_FLAG_PAUSE_EXIT)

local prevMag, prevYaw = 0, 0
function act_kirby_swim(m)
	m.health = m.health + 1

	local dirAngle = 0
	local downA, downZ = (m.controller.buttonDown & A_BUTTON) ~= 0, (m.controller.buttonDown & Z_TRIG) ~= 0
	
	local isOnSurface = m.pos.y >= m.waterLevel - 100
	local isMoving = downA or downZ or m.intendedMag ~= 0
	local animID, animFrame = m.marioObj.header.gfx.animInfo.animID, m.marioObj.header.gfx.animInfo.animFrame
	if isOnSurface then
		if animID == CHAR_ANIM_KIRBY_IN_WATER_MOVE then
			play_sound(SOUND_OBJ_DIVING_IN_WATER, m.marioObj.header.gfx.cameraToObject)
			set_mario_particle_flags(m, PARTICLE_WATER_SPLASH, 0)
		end
		set_character_animation(m, isMoving and CHAR_ANIM_KIRBY_ABOVE_WATER_MOVE or CHAR_ANIM_KIRBY_ABOVE_WATER_IDLE) -- TODO: add moving anims
		if animID == CHAR_ANIM_KIRBY_ABOVE_WATER_MOVE and animFrame == 0 then play_sound(SOUND_ACTION_UNKNOWN434, m.marioObj.header.gfx.cameraToObject) end
	elseif animID ~= CHAR_ANIM_KIRBY_IN_WATER_FLUTTER or is_anim_at_end(m) ~= 0 then
		if animID == CHAR_ANIM_KIRBY_ABOVE_WATER_MOVE or animID == CHAR_ANIM_KIRBY_ABOVE_WATER_IDLE then
			play_sound(SOUND_OBJ_DIVING_INTO_WATER, m.marioObj.header.gfx.cameraToObject)
			set_mario_particle_flags(m, PARTICLE_SHALLOW_WATER_SPLASH, 0)
		end
		set_character_animation(m, CHAR_ANIM_KIRBY_IN_WATER_MOVE)
		if (animFrame == 0 or animFrame == 15) then play_sound(SOUND_ACTION_UNKNOWN434, m.marioObj.header.gfx.cameraToObject) end
		m.marioObj.header.gfx.animInfo.animAccel = ((math.abs(m.intendedMag) / 32) * 49152) + 16384
	end

	if downA and not downZ then
		if isOnSurface and (m.controller.buttonPressed & A_BUTTON) ~= 0 then
			if not m.heldObj then
				return set_mario_action(m, ACT_WATER_JUMP, 0)
			else
				return set_mario_action(m, ACT_HOLD_WATER_JUMP, 0)
			end
		else
			dirAngle = 7500
		end
	elseif downZ and not downA then
		dirAngle = -7500
	end

	if isOnSurface and not downZ then dirAngle = 0 end

	if dirAngle <= 0 then
		m.pos.y = m.pos.y + 1.5
	end

	if (m.controller.buttonPressed & B_BUTTON) ~= 0 and (m.intendedMag == 0 or m.forwardVel < 100) and not isOnSurface then
		play_sound(SOUND_ACTION_SWIM_FAST, m.marioObj.header.gfx.cameraToObject)
		m.marioObj.header.gfx.animInfo.animID = -1
		set_character_animation(m, CHAR_ANIM_KIRBY_IN_WATER_FLUTTER)
		m.marioObj.header.gfx.animInfo.animFrame = 0
		if m.forwardVel == 0 then
			-- TODO: spawn bubble
		end
		local ANGLE_LIMIT = 90
		local angleDiff = (sm64_to_degrees(m.faceAngle.y) - sm64_to_degrees(m.intendedYaw) + 180 + 360) % 360 - 180
		if angleDiff < -ANGLE_LIMIT or angleDiff > ANGLE_LIMIT then
			m.faceAngle.y = m.intendedYaw
		end
		m.forwardVel = m.intendedMag == 0 and 160 or 100
	end
	m.forwardVel = approach_f32_symmetric(m.forwardVel, 0, 3)

	m.faceAngle.x = approach_s16_symmetric(m.faceAngle.x, dirAngle, 500)
	if (prevMag == 0 and m.intendedMag ~= 0) and m.forwardVel <= 50 then
		play_sound(SOUND_ACTION_SWIM, m.marioObj.header.gfx.cameraToObject)
		m.faceAngle.y = m.intendedYaw
	end
	m.faceAngle.y = approach_s16_symmetric(m.faceAngle.y, m.intendedYaw, 700)

	local forwardVel = m.forwardVel / 10
	local angleX, angleZ = sins(m.faceAngle.y) * coss(m.faceAngle.x), coss(m.faceAngle.y) * coss(m.faceAngle.x)
	m.vel.x = approach_f32_symmetric(m.vel.x, (((m.intendedMag / 2) * angleX) + (forwardVel * 2 * angleX)) / (isOnSurface and 1.75 or 1), 8)
	m.vel.z = approach_f32_symmetric(m.vel.z, (((m.intendedMag / 2) * angleZ) + (forwardVel * 2 * angleZ)) / (isOnSurface and 1.75 or 1), 8)
	m.vel.y = approach_f32_symmetric(m.vel.y, math.clamp((dirAngle / 400) * (forwardVel + 1), -32, 32), 2)

	perform_water_step(m)
	set_swimming_at_surface_particles(m, PARTICLE_IDLE_WATER_WAVE)
	prevMag, prevYaw = m.intendedMag, m.intendedYaw
end

hook_mario_action(ACT_KIRBY_SWIM, act_kirby_swim)