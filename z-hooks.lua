if incompatibilityCond then return 0 end

-- KIRBY VARS --
for i = 0, (MAX_PLAYERS - 1) do
	local p = gPlayerSyncTable[i]
	p.kirbyCopyAbility_JJJ = 0
	p.kirbyToAbility = 0

	p.kirbyIsAbilityAction = false

	p.hasAddedHatFromKirby_JJJ = false
	
	p.kirbyFallTimer_JJJ = 0
	p.kirbyPuffCeiling_JJJ = 0
	p.kirbyHasMovedStick_JJJ = false
	p.kirbyForwardVel = 0
	p.kirbyVelX = 0
	p.kirbyVelY = 0
	p.kirbyVelZ = 0
	p.kirbyPuffTimer_JJJ = 0
	p.kirbyHasPuffed_JJJ = false
	p.kirbyDodgeStick = false
	p.kirbyDodgeX = 0
	p.kirbyDodgeY = 0
	
	p.kirbyMouthCounter_JJJ = 0 -- How many objects in Kirby's mouth?
	
	p.kirbyScaleY = 1000
	p.kirbyMouthState = 0
	p.kirbySplineFrame = 0
	p.kirbySlideTimer = 0
	p.kirbySlideCount = 0
	p.kirbyAltCostume = 1

	p.dededeIsHammer_JJJ = false
	p.dededeHasSuperJump_JJJ = false
	p.hasKirbyDied = false
end

if charSelect then
	
	hook_event(HOOK_BEFORE_SET_MARIO_ACTION, function (m, incomingAction)
		if m.action == ACT_BEING_INHALED and incomingAction ~= ACT_GRABBED and (m.marioObj.header.gfx.node.flags & GRAPH_RENDER_ACTIVE) == 0 then -- Fix to prevent inhaled player from being unvisible when preforming other actions while in the inhaled action.
			m.marioObj.header.gfx.node.flags = m.marioObj.header.gfx.node.flags | GRAPH_RENDER_ACTIVE
			local mOther = gMarioStates[network_local_index_from_global(m.marioObj.oKirbySuckPlayer)]
			gPlayerSyncTable[mOther.playerIndex].kirbyMouthCounter_JJJ = 0
			play_character_sound(mOther, CHAR_SOUND_PUNCH_HOO)
		end

		-- Global scaling stuff, meant to work even without movesets.
		local idx = m.playerIndex
		local currChar = charSelect.character_get_current_number(idx)
		if (currChar == kirbyCharID or currChar == dededeCharID) then
			local dededeMult = currChar == dededeCharID and 0.75 or 1
			if incomingAction == ACT_JUMP or incomingAction == ACT_DOUBLE_JUMP or incomingAction == ACT_TRIPLE_JUMP or (incomingAction == ACT_WALL_KICK_AIR and is_moveset_off()) or
			(((m.action == ACT_START_CROUCHING or m.action == ACT_CROUCHING or m.action == ACT_STOP_CROUCHING) and incomingAction == ACT_BACKFLIP) or
			incomingAction == ACT_LONG_JUMP or (incomingAction == ACT_FORWARD_ROLLOUT and m.action ~= ACT_KIRBY_DODGE) or incomingAction == ACT_BACKWARD_ROLLOUT
			 or incomingAction == ACT_DOUBLE_JUMP or incomingAction == ACT_TRIPLE_JUMP or incomingAction == ACT_SIDE_FLIP) then
				gPlayerSyncTable[idx].kirbyScaleY = 1000; m.marioObj.header.gfx.scale.y = 1
			end
			if incomingAction == ACT_START_CROUCHING or incomingAction == ACT_CROUCH_SLIDE then gPlayerSyncTable[idx].kirbyScaleY = 2500 * dededeMult; m.marioObj.header.gfx.scale.y = 2.5 * dededeMult end
		end
	end)
	
	local function kirbyBeforeActions(m, incomingAction, actionArg)
		local idx = m.playerIndex
		local floorObjectVel = (m.floor and m.floor.object and m.floor.object.oForwardVel) or 0

		if m.action == ACT_KIRBY_INHALE then audio_sample_stop(KIRBY_SOUND_INHALE); audio_sample_stop(DEDEDE_SOUND_INHALE) end

		local currChar = charSelect.character_get_current_number(idx)
		if currChar ~= dededeCharID then
			local hR = call_kirby_copy_hook(m.playerIndex, HOOK_BEFORE_SET_MARIO_ACTION, m, incomingAction)
			if hR ~= nil then
				return hR
			end
		end

		if (incomingAction & ACT_FLAG_RIDING_SHELL) == 0
		and ((m.area.camera and gLakituState) and (m.area.camera.mode == CAMERA_MODE_BEHIND_MARIO or gLakituState.mode == CAMERA_MODE_BEHIND_MARIO))
		and m.playerIndex == 0 then
			m.area.camera.mode = CAMERA_MODE_NEWCAM
       		gLakituState.mode = CAMERA_MODE_NEWCAM
		end


		if gGlobalSyncTable.kirbyCanAirRide then
			if (incomingAction == ACT_RIDING_SHELL_GROUND or incomingAction == ACT_RIDING_SHELL_FALL or incomingAction == ACT_RIDING_SHELL_JUMP) then
				m.forwardVel = 0
				return ACT_KIRBY_AIRRIDE
			end
		elseif incomingAction == ACT_CROUCH_SLIDE and m.action == ACT_RIDING_SHELL_GROUND then
			gPlayerSyncTable[m.playerIndex].kirbyDodgeStick = true
		end

		if m.action == ACT_KIRBY_SWIM then m.forwardVel = math.clamp(m.forwardVel, -16, 16) end

		if incomingAction == ACT_GROUND_POUND_LAND and currChar == dededeCharID and (m.flags & MARIO_METAL_CAP) ~= 0 and idx == 0 then
			--for i = 1, 4 do
			set_camera_shake_from_hit(SHAKE_LARGE_DAMAGE)
			play_sound(SOUND_GENERAL2_BOBOMB_EXPLOSION, m.marioObj.header.gfx.cameraToObject)

			local space = 65535 / 3
			for i = 1, 3 do
				local fireball = spawn_sync_object(id_bhvDededeBouncingFireball_JJJ, E_MODEL_RED_FLAME, m.pos.x + sins(m.faceAngle.y) * 275, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 275, function (o)
					o.oMoveAngleYaw = m.marioObj.oMoveAngleYaw + (space * i)
					o.oBehParams = 3
					o.oIntangibleTimer = 0
				end)
				fireball.oHomeX = fireball.oPosX
				fireball.oHomeY = fireball.oPosY
				fireball.oHomeZ = fireball.oPosZ
				local size = 3.1875
				obj_scale_xyz(fireball, size, size, size)
			end
			--obj_mark_for_deletion(fireballSpawner)
            --end
		end

		if incomingAction == ACT_START_CROUCHING or incomingAction == ACT_CROUCH_SLIDE then
			play_kirby_sound(KIRBY_SOUND_LAND, m.pos, 0.375)
		end

		-- gCurrLevelNum == LEVEL_BOWSER_1 || gCurrLevelNum == LEVEL_BOWSER_2
		local currLevel = gNetworkPlayers[m.playerIndex].currLevelNum
		if (incomingAction == ACT_STAR_DANCE_EXIT or incomingAction == ACT_STAR_DANCE_WATER) and (currLevel == LEVEL_BOWSER_1 or currLevel == LEVEL_BOWSER_2) then return ACT_KIRBY_DANCE_KEY end
		if incomingAction == ACT_JUMBO_STAR_CUTSCENE then gPlayerSyncTable[idx].kirbySplineFrame = 0; return ACT_KIRBY_JUMBO_STAR end
		if (incomingAction == ACT_PULLING_DOOR or incomingAction == ACT_PUSHING_DOOR) and gPlayerSyncTable[idx].kirbyMouthCounter_JJJ < 0 then
			return 1
		end

		if incomingAction ~= ACT_BUBBLED then
			if incomingAction == ACT_BURNING_FALL or incomingAction == ACT_BURNING_JUMP or incomingAction == ACT_BURNING_GROUND then
				if m.action == ACT_KIRBY_HURT_LAVA then return 1 end
				m.hurtCounter = m.hurtCounter + 8
				return ACT_KIRBY_HURT_LAVA
			end

			if incomingAction == ACT_DEATH_ON_BACK or incomingAction == ACT_STANDING_DEATH
			or incomingAction == ACT_DEATH_ON_STOMACH or incomingAction == ACT_ELECTROCUTION or incomingAction == ACT_SUFFOCATION then
				return ACT_KIRBY_DEATH
			end

			if incomingAction == ACT_FORWARD_WATER_KB or incomingAction == ACT_BACKWARD_WATER_KB then play_kirby_sound(KIRBY_SOUND_HURT, m.pos, 1) end

			if m.hurtCounter > 0 and not (incomingAction == ACT_BACKWARD_WATER_KB or incomingAction == ACT_FORWARD_WATER_KB or incomingAction == ACT_KIRBY_HURT_LAVA) then
				if m.action == ACT_KIRBY_HURT_FORWARD or m.action == ACT_KIRBY_HURT_BACKWARD then return 1 end
				if incomingAction == ACT_HARD_FORWARD_GROUND_KB or incomingAction == ACT_FORWARD_GROUND_KB or incomingAction == ACT_SOFT_FORWARD_GROUND_KB
				or incomingAction == ACT_FORWARD_AIR_KB or incomingAction == ACT_HARD_FORWARD_AIR_KB then
					return ACT_KIRBY_HURT_FORWARD
				else
					return ACT_KIRBY_HURT_BACKWARD
				end
			end
		--elseif idx == 0 and gPlayerSyncTable[idx].hasKirbyDied then
			--disable_time_stop(); camera_unfreeze(); 
			--gPlayerSyncTable[idx].hasKirbyDied = false
		end

		if ((incomingAction & ACT_FLAG_SWIMMING) ~= 0)
		   and incomingAction ~= ACT_WATER_PLUNGE and incomingAction ~= ACT_BACKWARD_WATER_KB and incomingAction ~= ACT_FORWARD_WATER_KB
		   and incomingAction ~= ACT_WATER_SHOCKED and incomingAction ~= ACT_VERTICAL_WIND then
			return ACT_KIRBY_SWIM
		end

		if currChar == dededeCharID and gPlayerSyncTable[idx].kirbyMouthCounter_JJJ ~= 0 and m.action ~= ACT_DEDEDE_FULL_AIM then
			return ACT_DEDEDE_FULL_AIM
		end
		
		--local dededeMult = currChar == dededeCharID and 0.75 or 1
		--if incomingAction == ACT_JUMP or incomingAction == ACT_KIRBY_PUFF or incomingAction == ACT_KIRBY_DODGE then gPlayerSyncTable[idx].kirbyScaleY = 1000; m.marioObj.header.gfx.scale.y = 1 end
		--if incomingAction == ACT_START_CROUCHING or incomingAction == ACT_CROUCH_SLIDE then gPlayerSyncTable[idx].kirbyScaleY = 2500 * dededeMult; m.marioObj.header.gfx.scale.y = 2.5 * dededeMult end

		if incomingAction == ACT_AIR_HIT_WALL or incomingAction == ACT_SOFT_BONK then
			mario_set_forward_vel(m, 0.0)
			if m.action == ACT_LONG_JUMP then
				play_character_sound(m, CHAR_SOUND_UH)
				play_kirby_sound(KIRBY_SOUND_LAND, m.pos, 1)
				mario_set_forward_vel(m, -20)
				m.vel.y = 20
				return ACT_FREEFALL
			else
				return 1
			end
		end
		
		if incomingAction == ACT_JUMP_KICK and m.action == ACT_KIRBY_PUFF then
			if m.playerIndex == 0 then
				local airDist = currChar == kirbyCharID and 50 or 100
				spawn_sync_object(id_bhvKirbyAir_JJJ, E_MODEL_KIRBY_AIR, m.pos.x, m.pos.y + airDist, m.pos.z, function(o)
					o.oMoveAngleYaw = m.faceAngle.y
					o.oForwardVel = m.forwardVel + floorObjectVel + 64
				end)
			end
		end
		
		if incomingAction == ACT_PUTTING_ON_CAP then
			if m.action == ACT_READING_NPC_DIALOG then
				return ACT_IDLE
			else
				m.marioObj.header.gfx.angle.y = m.area.camera.yaw
				m.faceAngle.y = m.marioObj.header.gfx.angle.y
				return ACT_KIRBY_POWERUP
			end
		end

		if (incomingAction == ACT_SLIDE_KICK or (incomingAction == ACT_PUNCHING and m.action == ACT_CROUCHING)) and currChar == dededeCharID and not gPlayerSyncTable[m.playerIndex].dededeIsHammer_JJJ then
			return ACT_DEDEDE_GORDO
		end
		
		if incomingAction == ACT_BACKWARD_GROUND_KB and m.action == ACT_SLIDE_KICK_SLIDE then
			return ACT_FORWARD_ROLLOUT
		end
		
		if incomingAction == ACT_LEDGE_GRAB or incomingAction == ACT_LEDGE_CLIMB_DOWN then
			if incomingAction == ACT_LEDGE_CLIMB_DOWN then 
				m.faceAngle.y = m.faceAngle.y + degrees_to_sm64(180) 
				m.vel.y = 0
				return ACT_FREEFALL
			else
				m.particleFlags = m.particleFlags | PARTICLE_SPARKLES
				m.forwardVel = 0
				return ACT_FORWARD_ROLLOUT
			end
		end
		
		if incomingAction == ACT_WALL_KICK_AIR then
			if (m.action & ACT_FLAG_ON_POLE) == 0 then
				m.faceAngle.y = m.faceAngle.y + degrees_to_sm64(180)
				return 1
			else
				m.forwardVel = 32
				gPlayerSyncTable[idx].kirbyScaleY = 1000; m.marioObj.header.gfx.scale.y = 1
				return ACT_JUMP
			end
		end

		if incomingAction == ACT_START_CRAWLING and m.action == ACT_CROUCHING then
			if not gPlayerSyncTable[idx].kirbyDodgeStick then
				m.vel.y = 32
				if m.forwardVel < 64 then m.forwardVel = 64 end
				gPlayerSyncTable[idx].kirbyDodgeStick = true
				play_character_sound(m, CHAR_SOUND_YAH_WAH_HOO)
				return ACT_KIRBY_DODGE
			else
				return 1
			end
		end

		if gPlayerSyncTable[m.playerIndex].dededeIsHammer_JJJ then
			if incomingAction == ACT_DIVE or incomingAction == ACT_JUMP_KICK
			 or incomingAction == ACT_PUNCHING or incomingAction == ACT_MOVE_PUNCHING or incomingAction == ACT_READING_SIGN
			 or incomingAction == ACT_GRAB_POLE_FAST or incomingAction == ACT_GRAB_POLE_SLOW
			 or incomingAction == ACT_PUSHING_DOOR or incomingAction == ACT_PULLING_DOOR then
				if (incomingAction == ACT_DIVE and m.pos.y ~= m.floorHeight) or incomingAction == ACT_JUMP_KICK then
					return ACT_DEDEDE_HAMMER_AIR
				elseif incomingAction == ACT_PUNCHING or incomingAction == ACT_MOVE_PUNCHING or (incomingAction == ACT_DIVE and m.pos.y == m.floorHeight) then
					return ACT_DEDEDE_HAMMER_DOWN
				end
				return 1
			end
		end
		
		if not gPlayerSyncTable[m.playerIndex].dededeIsHammer_JJJ and incomingAction ~= ACT_PICKING_UP and (incomingAction == ACT_DIVE
		or (incomingAction == ACT_PUNCHING and m.action ~= ACT_CROUCHING) or incomingAction == ACT_MOVE_PUNCHING
		or (incomingAction == ACT_JUMP_KICK and m.action ~= ACT_KIRBY_PUFF)) or incomingAction == ACT_WATER_PUNCH then
			if currChar == dededeCharID and incomingAction == ACT_DIVE and m.action ~= ACT_VERTICAL_WIND and m.pos.y == m.floorHeight then return end
			if gPlayerSyncTable[idx].kirbyMouthCounter_JJJ ~= 0	then
				m.forwardVel = 0
				if m.playerIndex == 0 and gPlayerSyncTable[idx].kirbyMouthCounter_JJJ > 0 then
					local pitch = (m.action & ACT_FLAG_SWIMMING) ~= 0 and m.faceAngle.x or 0
					local airDist = currChar == kirbyCharID and 0 or 25
					spawn_sync_object(id_bhvKirbyStar_JJJ, E_MODEL_KIRBY_STAR, m.pos.x, m.pos.y + airDist, m.pos.z, function(o)
						o.oMoveAnglePitch = pitch
						o.oMoveAngleYaw = m.faceAngle.y
						o.oBehParams = math.min(gPlayerSyncTable[m.playerIndex].kirbyMouthCounter_JJJ, 4)
						o.oForwardVel = m.forwardVel + floorObjectVel + 48
						o.parentObj = m.marioObj
					end)
				end
				gPlayerSyncTable[idx].kirbyMouthCounter_JJJ = 0
				gPlayerSyncTable[idx].kirbyToAbility = 0
				queue_rumble_data_mario(m, 5, 15)
				if incomingAction ~= ACT_WATER_PUNCH then
					m.vel.y = 24
					return ACT_JUMP_KICK
				end
			elseif incomingAction ~= ACT_WATER_PUNCH and incomingAction ~= ACT_DIVE_SLIDE then
				if m.pos.y == m.floorHeight then m.vel.y = 0 end
				return ACT_KIRBY_INHALE
			end
		end

		if ((m.action == ACT_START_CROUCHING or m.action == ACT_CROUCHING or m.action == ACT_STOP_CROUCHING) and incomingAction == ACT_BACKFLIP) or
			incomingAction == ACT_LONG_JUMP or (incomingAction == ACT_FORWARD_ROLLOUT and m.action ~= ACT_KIRBY_DODGE) or incomingAction == ACT_BACKWARD_ROLLOUT or incomingAction == ACT_DOUBLE_JUMP or incomingAction == ACT_TRIPLE_JUMP or incomingAction == ACT_SIDE_FLIP then
			--(incomingAction == ACT_FORWARD_ROLLOUT and m.action ~= ACT_KIRBY_DODGE) or incomingAction == ACT_BACKWARD_ROLLOUT or incomingAction == ACT_DOUBLE_JUMP or incomingAction == ACT_TRIPLE_JUMP or incomingAction == ACT_SIDE_FLIP then
			--gPlayerSyncTable[idx].kirbyScaleY = 1000; m.marioObj.header.gfx.scale.y = 1
			if currChar == dededeCharID and (incomingAction == ACT_BACKFLIP or incomingAction == ACT_LONG_JUMP) and not gPlayerSyncTable[idx].dededeHasSuperJump_JJJ then
				return ACT_DEDEDE_JUMP
			else
				--djui_chat_message_create("moved!")
				--return m.action == ACT_DIVE_SLIDE and 1 or ACT_JUMP
				return ACT_JUMP
			end
		end

		--if gPlayerSyncTable[idx].kirbyFallTimer_JJJ > 40 and m.action == ACT_VERTICAL_WIND and incomingAction == ACT_DIVE_SLIDE then
		if m.action == ACT_VERTICAL_WIND and incomingAction == ACT_DIVE_SLIDE then
			for i = 1, 3 do
				spawn_non_sync_object(id_bhvPoundTinyStarParticle, E_MODEL_CARTOON_STAR, m.pos.x, m.pos.y, m.pos.z, function (o) 
					o.oMoveAngleYaw = (i * 65536) / 3;
				end)
			end
			gPlayerSyncTable[idx].kirbyFallTimer_JJJ = 0
			return ACT_FORWARD_ROLLOUT
		end

		if currChar == dededeCharID and incomingAction == ACT_DIVE_SLIDE and m.action == ACT_DIVE then
			m.vel.y = 24
			return ACT_DEDEDE_DIVE_SLIDE
		end
	end

	charSelect.character_hook_moveset(kirbyCharID, HOOK_BEFORE_SET_MARIO_ACTION, kirbyBeforeActions)
	charSelect.character_hook_moveset(dededeCharID, HOOK_BEFORE_SET_MARIO_ACTION, kirbyBeforeActions)
	
	local function kirbyActions(m)
		local idx = m.playerIndex

		local currChar = charSelect.character_get_current_number(idx)
		if currChar ~= dededeCharID then
			local hR = call_kirby_copy_hook(m.playerIndex, HOOK_ON_SET_MARIO_ACTION, m)
			if hR ~= nil then
				return hR
			end
		end

		if m.action == ACT_PUNCHING and m.prevAction == ACT_CROUCHING then
			set_mario_action(m, ACT_SLIDE_KICK, 0)
			return
		end
		if m.action == ACT_JUMP and (m.prevAction & ACT_FLAG_ON_POLE) ~= 0 then
			m.actionArg = 1
		end
		if m.action == ACT_SLIDE_KICK then
			play_kirby_sound(KIRBY_SOUND_SLIDE, m.pos, 1)
			set_mario_action(m, ACT_KIRBY_SLIDE, 0)
			m.vel.y = 0
			if m.forwardVel < 64 then m.forwardVel = 64 end
			if gPlayerSyncTable[idx].kirbySlideTimer > 0 then
				gPlayerSyncTable[idx].kirbySlideCount = gPlayerSyncTable[idx].kirbySlideCount + 1
				m.forwardVel = math.min(m.forwardVel + (12 * gPlayerSyncTable[idx].kirbySlideCount), 100)
			end
			gPlayerSyncTable[idx].kirbySlideTimer = 40
			return
		end
	end

	charSelect.character_hook_moveset(kirbyCharID, HOOK_ON_SET_MARIO_ACTION, kirbyActions)
	charSelect.character_hook_moveset(dededeCharID, HOOK_ON_SET_MARIO_ACTION, kirbyActions)
	
	local function check_flags(m, allowedFlags)
		local prohibitedFlags = {
			ACT_FLAG_SWIMMING, 
			ACT_FLAG_METAL_WATER, 
			ACT_FLAG_INTANGIBLE, 
			ACT_FLAG_INVULNERABLE, 
			ACT_FLAG_ON_POLE, 
			ACT_FLAG_WATER_OR_TEXT, 
			ACT_FLAG_BUTT_OR_STOMACH_SLIDE, 
			ACT_FLAG_HANGING, 
			ACT_FLAG_RIDING_SHELL, 
		}
		for i = 1, #prohibitedFlags do
			if allowedFlags then
				for j = 1, #allowedFlags do
					if prohibitedFlags[i] == allowedFlags[j] then
						goto continue
					end
				end
			end
			if (m.action & prohibitedFlags[i]) ~= 0 then
				return false
			end
			::continue::
		end
		return true
	end
	
	function kirby_remove_ability(m)
		-- TODO: Spawn Copy Ability Essence
		--if m.playerIndex ~= 0 then return end
		local p = gPlayerSyncTable[m.playerIndex]
		if p.kirbyCopyAbility_JJJ and p.kirbyCopyAbility_JJJ ~= 0 then
			p.kirbyIsAbilityAction = false
			if not (charSelect.is_menu_open() or m.action == ACT_KIRBY_HELLO) then
				if m.pos.y == m.floorHeight then
					drop_and_set_mario_action(m, m.intendedMag > 0 and ACT_WALKING or ACT_IDLE, 0)
				else
					drop_and_set_mario_action(m, ACT_FREEFALL, 0)
				end
			end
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
			spawn_sync_object(id_bhvKirbyAbilityStar_JJJ, E_MODEL_ABILITY_STAR, m.pos.x, m.pos.y, m.pos.z, function (o)
				o.oMoveAngleYaw = m.marioObj.oMoveAngleYaw
				o.oBehParams = p.kirbyCopyAbility_JJJ
			end)
		end
		p.kirbyCopyAbility_JJJ = 0
		if m.playerIndex == 0 then
			charSelect.character_edit(kirbyCharID, nil, nil, nil, nil, E_MODEL_KIRBY)
			charSelect.character_edit_costume(kirbyCharID, 2, nil, nil, nil, nil, E_MODEL_KIRBY)
		end
	end

	local hasBowserSwingSound = false
	local prevPowerup = 0
	local sParticleTimer = 4
	local function kirbyPostUpdate(m)
		local idx = m.playerIndex
		local currChar = charSelect.character_get_current_number(idx)

		if m.playerIndex == 0 then
			gPlayerSyncTable[idx].kirbySlideTimer = gPlayerSyncTable[idx].kirbySlideTimer - 1
			if gPlayerSyncTable[idx].kirbySlideTimer < 0 then
				gPlayerSyncTable[idx].kirbySlideTimer = 0
				gPlayerSyncTable[idx].kirbySlideCount = 0
			end
		end
		
		if currChar == kirbyCharID then
			-- Debug Api
			--if m.controller.buttonPressed & D_JPAD ~= 0 then
				--gPlayerSyncTable[0].kirbyCopyAbility_JJJ = 4
			--end

			if m.playerIndex == 0 and prevPowerup ~= gPlayerSyncTable[0].kirbyCopyAbility_JJJ then
				if gPlayerSyncTable[0].kirbyCopyAbility_JJJ ~= 0 then
					set_mario_action(m, ACT_PUTTING_ON_CAP, 0)
					charSelect.character_edit(kirbyCharID, nil, nil, nil, nil, kirbyAbilityHooks[gPlayerSyncTable[0].kirbyCopyAbility_JJJ].model)
					charSelect.character_edit_costume(kirbyCharID, 2, nil, nil, nil, nil, kirbyAbilityHooks[gPlayerSyncTable[0].kirbyCopyAbility_JJJ].model)
				end
				prevPowerup = gPlayerSyncTable[0].kirbyCopyAbility_JJJ
			end

			if m.marioObj.header.gfx.animInfo.animID ~= charSelect.CS_ANIM_MENU then
				m.capTimer = 0
				m.flags = m.flags & ~(MARIO_WING_CAP | MARIO_METAL_CAP | MARIO_VANISH_CAP)
				local hR = call_kirby_copy_hook(idx, HOOK_MARIO_UPDATE, m)
				if hR ~= nil then
					return hR
				end
			else
				m.capTimer = 1
			end
			
			if m.playerIndex == 0 then
				if check_flags(m) and (m.controller.buttonPressed & L_TRIG) ~= 0 and m.action ~= ACT_KIRBY_HELLO and m.pos.y == m.floorHeight and m.forwardVel == 0 then
					set_mario_action(m, ACT_KIRBY_HELLO, currChar == dededeCharID and 1 or 0)
				end

				if check_flags(m, {ACT_FLAG_INVULNERABLE, ACT_FLAG_METAL_WATER}) and (m.controller.buttonPressed & X_BUTTON) ~= 0 and gPlayerSyncTable[0].kirbyCopyAbility_JJJ ~= 0 then -- Alternative/Traditional way of getting rid of a copy ability.
					kirby_remove_ability(m)
				end
			end
		elseif currChar == dededeCharID and not (m.heldObj or m.action == ACT_DEDEDE_GORDO or m.action == ACT_DEDEDE_HAMMER_FLIP or m.action == ACT_DEDEDE_HAMMER_UP
		or m.action == ACT_DEDEDE_HAMMER_DOWN or m.action == ACT_GROUND_POUND) and check_flags(m) and m.playerIndex == 0 then
			if (m.controller.buttonPressed & L_TRIG) ~= 0 then
				if m.pos.y ~= m.floorHeight
				 and m.action ~= ACT_DEDEDE_HAMMER_AIR and m.action ~= ACT_KIRBY_PUFF
				 and not (gPlayerSyncTable[idx].dededeHasAirSpin_JJJ or gPlayerSyncTable[idx].dededeIsHammer_JJJ) then
					drop_and_set_mario_action(m, ACT_DEDEDE_HAMMER_AIR, 0)
				elseif m.pos.y == m.floorHeight then
					if not gPlayerSyncTable[0].dededeIsHammer_JJJ and m.action ~= ACT_DEDEDE_HAMMER_SPIN then
						if m.forwardVel == 0 then
							drop_and_set_mario_action(m, ACT_DEDEDE_HAMMER_UP, 0)
							gPlayerSyncTable[0].dededeIsHammer_JJJ = true
						elseif not (m.action == ACT_STOMACH_SLIDE or m.action == ACT_STOMACH_SLIDE_STOP or m.forwardVel < 0)
							and m.pos.y == m.floorHeight and mario_floor_is_steep(m) == 0 and m.action == ACT_WALKING then
							set_mario_action(m, ACT_DEDEDE_HAMMER_SPIN, 0)
							m.forwardVel = 64
						end
					end
				end
			elseif (m.controller.buttonDown & L_TRIG) == 0 and gPlayerSyncTable[0].dededeIsHammer_JJJ then
				drop_and_set_mario_action(m, m.pos.y == m.floorHeight and ACT_DEDEDE_HAMMER_DOWN or ACT_DEDEDE_HAMMER_AIR, 0)
				gPlayerSyncTable[0].dededeIsHammer_JJJ = false
			end
		end

		if m.playerIndex ~= 0 then return end

		if currChar == dededeCharID and (m.action & ACT_FLAG_SWIMMING) ~= 0 and gPlayerSyncTable[0].dededeIsHammer_JJJ then
			gPlayerSyncTable[0].dededeIsHammer_JJJ = false
		end

		if (m.action == ACT_CROUCHING or m.action == ACT_CROUCH_SLIDE) and (m.controller.stickX == 0 and m.controller.stickY == 0) then
			gPlayerSyncTable[idx].kirbyDodgeStick = false
		end

		if ((m.action == ACT_CROUCHING or m.action == ACT_CROUCH_SLIDE) or (m.action & ACT_GROUP_MASK) == ACT_GROUP_CUTSCENE) and gPlayerSyncTable[idx].kirbyMouthCounter_JJJ > 0 then -- Eat the contents
			if gPlayerSyncTable[idx].kirbyToAbility ~= 0 and currChar == kirbyCharID then
				gPlayerSyncTable[idx].kirbyCopyAbility_JJJ = gPlayerSyncTable[idx].kirbyToAbility
				gPlayerSyncTable[idx].kirbyToAbility = 0
			else
				play_character_sound(m, CHAR_SOUND_PUNCH_WAH)
			end
			if not (m.action == ACT_CROUCHING or m.action == ACT_CROUCH_SLIDE) then
				m.marioObj.header.gfx.scale.y = 0.75
			end
			gPlayerSyncTable[idx].kirbyMouthCounter_JJJ = 0
		end
	
		if (m.action & (ACT_FLAG_INTANGIBLE | ACT_FLAG_INVULNERABLE)) ~= 0 then
			gPlayerSyncTable[idx].kirbyHasPuffed_JJJ = false -- Added just in case Kirby's puffing gets interrupted, be it by attack.
			gPlayerSyncTable[idx].kirbyPuffTimer_JJJ = 0
			gPlayerSyncTable[idx].dededeHasSuperJump_JJJ = false
			return
		end

		if m.pos.y == m.floorHeight and m.action ~= ACT_DEDEDE_JUMP then
			gPlayerSyncTable[idx].dededeHasAirSpin_JJJ = false
			gPlayerSyncTable[idx].dededeHasSuperJump_JJJ = false
		end
		
		if m.action == ACT_SLIDE_KICK and m.vel.y < 0 then
			m.vel.y = 0
		end
		
		if m.action ~= ACT_KIRBY_PUFF and ((m.action & ACT_FLAG_SWIMMING) ~= 0 or m.action == ACT_TWIRLING or m.pos.y == m.floorHeight) then
			gPlayerSyncTable[idx].kirbyPuffCeiling_JJJ = m.marioObj.header.gfx.pos.y + 1100
		end

		if currChar == dededeCharID and (m.action == ACT_GROUND_POUND and m.actionArg ~= 2) and (m.input & INPUT_A_PRESSED) ~= 0 and not gPlayerSyncTable[idx].dededeHasSuperJump_JJJ then
			return set_mario_action(m, ACT_DEDEDE_JUMP, 0)
		end

		if m.vel.y > 0 then gPlayerSyncTable[idx].kirbyFallTimer_JJJ = 0 end -- Shrimple as that!
		
		if m.pos.y ~= m.floorHeight and gPlayerSyncTable[idx].kirbyMouthCounter_JJJ == 0
			and (m.action & (ACT_FLAG_SWIMMING | ACT_FLAG_METAL_WATER | ACT_FLAG_HANGING | ACT_FLAG_RIDING_SHELL | ACT_FLAG_SWIMMING_OR_FLYING)) == 0 and not gPlayerSyncTable[idx].dededeIsHammer_JJJ
			and m.action ~= ACT_SOFT_BONK and m.action ~= ACT_TOP_OF_POLE_JUMP and m.action ~= ACT_KIRBY_PUFF and m.action ~= ACT_SHOT_FROM_CANNON
			and m.action ~= ACT_WATER_JUMP and m.action ~= ACT_GROUND_POUND and m.action ~= ACT_BUBBLED and m.action ~= ACT_KIRBY_INHALE and m.heldObj == nil then
			gPlayerSyncTable[idx].kirbyFallTimer_JJJ = gPlayerSyncTable[idx].kirbyFallTimer_JJJ + 1
			if gPlayerSyncTable[idx].kirbyFallTimer_JJJ > 40 and (m.action == ACT_JUMP or m.action == ACT_FREEFALL or m.action == ACT_JUMP_KICK or m.action == ACT_TOP_OF_POLE_JUMP) and m.vel.y < 0 then
				m.marioObj.header.gfx.animInfo.animID = -1
				drop_and_set_mario_action(m, ACT_VERTICAL_WIND, 0)
				set_mario_animation(m, MARIO_ANIM_AIRBORNE_ON_STOMACH)
				m.flags = (m.flags | MARIO_MARIO_SOUND_PLAYED) & ~MARIO_KICKING
				m.actionState = 1
			end
			if gPlayerSyncTable[idx].kirbyHasPuffed_JJJ and gPlayerSyncTable[idx].kirbyFallTimer_JJJ >= 10 and m.pos.y < gPlayerSyncTable[idx].kirbyPuffCeiling_JJJ and gPlayerSyncTable[idx].kirbyPuffTimer_JJJ < PUFF_TIMER_LIMIT then
				gPlayerSyncTable[idx].kirbyHasPuffed_JJJ = false
			end
			if (m.input & INPUT_A_PRESSED) ~= 0 and m.pos.y - m.floorHeight > 75 and not (m.action == ACT_JUMP and m.actionArg ~= 0 and gPlayerSyncTable[idx].kirbyFallTimer_JJJ < 2) then
				if currChar == dededeCharID and (m.flags & MARIO_WING_CAP) ~= 0 then 
					if m.action ~= ACT_GROUND_POUND and m.action ~= ACT_FLYING_TRIPLE_JUMP then
						spawn_mist_particles_variable(20, -20, 10)
						play_sound(SOUND_ACTION_TWIRL, m.marioObj.header.gfx.cameraToObject)
						drop_and_set_mario_action(m, ACT_FLYING_TRIPLE_JUMP, 0)
						m.angleVel.x = 0
						m.vel.y = 64
					end
				elseif not gPlayerSyncTable[idx].kirbyHasPuffed_JJJ then
					queue_rumble_data_mario(m, 1, 1)
					gPlayerSyncTable[idx].kirbyHasMovedStick_JJJ = false
					m.vel.y = 16
					drop_and_set_mario_action(m, ACT_KIRBY_PUFF, 0)
					if m.action == ACT_KIRBY_PUFF then
						play_character_sound(m, CHAR_SOUND_HOOHOO)
						set_mario_animation(m, CHAR_ANIM_KIRBY_PUFF_RISE)
					end
				end
			end
		else
			gPlayerSyncTable[idx].kirbyFallTimer_JJJ = 0
			if m.pos.y == m.floorHeight or (m.action & ACT_FLAG_SWIMMING) ~= 0 then
				gPlayerSyncTable[idx].kirbyHasPuffed_JJJ = false
				gPlayerSyncTable[idx].kirbyPuffTimer_JJJ = 0
			end
		end
		
		if m.action == ACT_JUMP or (m.action == ACT_JUMP_KICK and m.marioObj.header.gfx.animInfo.animFrame >= 8) or m.action == ACT_FREEFALL then -- Air turning!
			local dededeMult = currChar == dededeCharID and 0.4375 or 1
			m.faceAngle.y = approach_s16_symmetric(m.faceAngle.y, m.intendedYaw, (gPlayerSyncTable[m.playerIndex].kirbyMouthCounter_JJJ ~= 0 and 1000 or 1750) * dededeMult)
		end

		if m.action == ACT_HOLDING_BOWSER and gNetworkPlayers[0].currLevelNum == LEVEL_BOWSER_3 and (currChar == kirbyCharID or currChar == dededeCharID) then
			local nearestBowser = cur_obj_nearest_object_with_behavior(get_behavior_from_id(id_bhvBowser))
			if nearestBowser.oHealth == 1 then
				local nearestBomb = cur_obj_nearest_object_with_behavior(get_behavior_from_id(id_bhvBowserBomb)) -- Originally from Bowser QTE by Squishy6094
				local bombAngle = atan2s(nearestBomb.oPosZ - m.pos.z, nearestBomb.oPosX - m.pos.x)
				if m.angleVel.y >= 0xFFF and math.abs(math.s16(m.faceAngle.y - bombAngle)) < 0x800 then
					if not hasBowserSwingSound then play_character_sound(m, currChar == kirbyCharID and CHAR_SOUND_BOWSER_SWING or CHAR_SOUND_GROUND_POUND_WAH); queue_rumble_data_mario(m, 1, 1); hasBowserSwingSound = true end
				else
					hasBowserSwingSound = false
				end
			end
		end

		if currChar == dededeCharID and (m.flags & MARIO_METAL_CAP) ~= 0 then
			sParticleTimer = sParticleTimer + 1
			if sParticleTimer >= 4 then
				local randAngle = random_u16()
				local randPos = {}
				for i = 1, 3 do
					randPos[i] = i == 2 and ((random_float() * 200) + 25) or ((random_float() * 25) + 100)
				end
				spawn_sync_object(id_bhvDededeSpark_JJJ, E_MODEL_DEDEDE_SPARK, m.pos.x + sins(randAngle) * randPos[1], m.pos.y + randPos[2], m.pos.z + coss(randAngle) * randPos[3], nil)
				sParticleTimer = 0
			end
		else
			sParticleTimer = 4
		end
	end

	charSelect.character_hook_moveset(kirbyCharID, HOOK_MARIO_UPDATE, kirbyPostUpdate)
	charSelect.character_hook_moveset(dededeCharID, HOOK_MARIO_UPDATE, kirbyPostUpdate)
	
	local function kirbyPreUpdate(m)
		local idx = m.playerIndex
		local currChar = charSelect.character_get_current_number(idx)
		
		if idx ~= 0 then return end

		if m.action == ACT_GROUND_POUND and currChar == dededeCharID then
			local frame = m.marioObj.header.gfx.animInfo.animFrame
			if m.actionState == 0 then
				m.vel.y = 30
				m.actionState = 1
			elseif frame == 17 then
				spawn_sync_object(id_bhvDededeHammer_JJJ, E_MODEL_NONE, m.pos.x + sins(m.faceAngle.y) * 200, m.pos.y, m.pos.z + coss(m.faceAngle.y) * 200, function (o)
					o.parentObj = m.marioObj
					o.oEnemyLakituBlinkTimer = 2 -- "oDededeHitEnemy" doesn't want to friggin behave...........
				end)
			end
		end
		
		if m.action == ACT_CROUCH_SLIDE and (m.input & INPUT_NONZERO_ANALOG) ~= 0 then
			if m.prevAction == ACT_WALKING and m.actionArg == 0 then
				m.actionArg = 1
				gPlayerSyncTable[idx].kirbyDodgeStick = true
			elseif not gPlayerSyncTable[idx].kirbyDodgeStick then
				m.vel.y = 32
				if m.forwardVel < 64 then m.forwardVel = 64 end
				gPlayerSyncTable[idx].kirbyDodgeStick = true
				play_character_sound(m, CHAR_SOUND_YAH_WAH_HOO)
				set_mario_action(m, ACT_KIRBY_DODGE, 0)
			end
		end
		
		--if m.action == ACT_PUTTING_ON_CAP or (m.action == ACT_JUMP and m.actionArg == 1 and m.vel.y > 0 and charSelect.character_get_current_number() == kirbyCharID) then
		if m.action == ACT_PUTTING_ON_CAP then
			m.particleFlags = m.particleFlags | PARTICLE_SPARKLES
		end
		
		m.peakHeight = m.pos.y -- Disables fall damage.

		if m.action ~= ACT_KIRBY_PUFF and m.action ~= ACT_KIRBY_DODGE then
			gPlayerSyncTable[idx].kirbyForwardVel = m.forwardVel
		end
		
		gPlayerSyncTable[idx].kirbyVelX = m.vel.x
		gPlayerSyncTable[idx].kirbyVelY = m.vel.y
		gPlayerSyncTable[idx].kirbyVelZ = m.vel.z
	end

	charSelect.character_hook_moveset(kirbyCharID, HOOK_BEFORE_MARIO_UPDATE, kirbyPreUpdate)
	charSelect.character_hook_moveset(dededeCharID, HOOK_BEFORE_MARIO_UPDATE, kirbyPreUpdate)
	
	hook_event(HOOK_ON_PLAY_SOUND, function (soundBits, pos)
		local currCharLocal = charSelect.character_get_current_number()
		if (currCharLocal == kirbyCharID or currCharLocal == dededeCharID) and soundBits == SOUND_GENERAL_COLLECT_1UP then
			play_kirby_sound(KIRBY_SOUND_1UP, gGlobalSoundSource, 6)
			return NO_SOUND
		end
		for i = 0, MAX_PLAYERS - 1 do
			local m = gMarioStates[i]
			local currChar = charSelect.character_get_current_number(m.playerIndex)
			local checkPos = pos.x == m.marioObj.header.gfx.cameraToObject.x and pos.y == m.marioObj.header.gfx.cameraToObject.y and pos.z == m.marioObj.header.gfx.cameraToObject.z -- Shoutouts to "EmilyEmmi" for giving me advice on how to accomplish step sounds!
			if checkPos and (currChar == kirbyCharID or currChar == dededeCharID) then

				if (soundBits == SOUND_ACTION_BONK or soundBits == SOUND_ACTION_METAL_BONK) and m.action ~= ACT_SLIDE_KICK_SLIDE then -- Avoid sounds during bonk cancellation.
					return NO_SOUND
				elseif soundBits == SOUND_ACTION_TERRAIN_STEP or soundBits == SOUND_ACTION_TERRAIN_STEP + m.terrainSoundAddend
					   or soundBits == SOUND_ACTION_TERRAIN_STEP_TIPTOE or soundBits == SOUND_ACTION_TERRAIN_STEP_TIPTOE + m.terrainSoundAddend
					   or (currChar == dededeCharID and (soundBits == SOUND_ACTION_METAL_STEP or soundBits == SOUND_ACTION_METAL_STEP_TIPTOE or soundBits == SOUND_ACTION_METAL_STEP_WATER)) then
					play_kirby_sound(currChar == dededeCharID and KIRBY_SOUND_LAND or KIRBY_SOUND_STEP, m.pos, currChar == dededeCharID and 0.375 or 1)
					return NO_SOUND
				elseif currChar == dededeCharID and soundBits == SOUND_ACTION_METAL_HEAVY_LANDING then
					return SOUND_ACTION_TERRAIN_HEAVY_LANDING + m.terrainSoundAddend
				elseif soundBits == SOUND_ACTION_TERRAIN_LANDING or soundBits == SOUND_ACTION_TERRAIN_LANDING + m.terrainSoundAddend
					   or soundBits == SOUND_ACTION_TERRAIN_BODY_HIT_GROUND or soundBits == SOUND_ACTION_TERRAIN_BODY_HIT_GROUND + m.terrainSoundAddend
					   or (currChar == dededeCharID and (soundBits == SOUND_ACTION_METAL_LANDING or soundBits == SOUND_ACTION_METAL_LAND_WATER)) then
					play_kirby_sound(KIRBY_SOUND_LAND, m.pos, 1)
					return NO_SOUND
				elseif soundBits == SOUND_ACTION_TERRAIN_JUMP or soundBits == SOUND_ACTION_TERRAIN_JUMP + m.terrainSoundAddend
					   or soundBits == SOUND_ACTION_METAL_JUMP or soundBits == SOUND_ACTION_METAL_JUMP_WATER then
					return NO_SOUND
				end
			end
		end
	end)
	
	charSelect.character_hook_moveset(kirbyCharID, HOOK_ON_INTERACT, function(m) local idx = m.playerIndex; gPlayerSyncTable[idx].kirbyFallTimer_JJJ = 0 end)
	charSelect.character_hook_moveset(dededeCharID, HOOK_ON_INTERACT, function(m) local idx = m.playerIndex; gPlayerSyncTable[idx].kirbyFallTimer_JJJ = 0 end)
	
	-- I sure do hope there'll be a hook someday for when an object sparwns that takes into consideration its ideal loading position.
	--[[
	local capList = {{id_bhvWingCap, kirbyCaps.wing, KIRBY_COPY_ANGEL}, {id_bhvMetalCap, kirbyCaps.metal, KIRBY_COPY_STEEL}, {id_bhvVanishCap, kirbyCaps.normal, KIRBY_COPY_GHOST}}
	hook_event(HOOK_UPDATE, function ()
		local oBox = obj_get_first_with_behavior_id(id_bhvExclamationBox)
		while oBox do
			local m = nearest_mario_state_to_object(oBox)
			for i = 1, #capList do
				local currCap = capList[i]
				local bID, mID, cID = currCap[1], currCap[2], currCap[3]
				local o = obj_get_first_with_behavior_id(bID)
				while o do
					if not is_moveset_off() and obj_get_model_id_extended(o) == mID then
						if m.playerIndex == 0 then
							spawn_sync_object(id_bhvKirbyAbilityStar_JJJ, E_MODEL_ABILITY_STAR, o.oPosX, o.oPosY, o.oPosZ, function (o) o.oMoveAngleYaw = m.marioObj.oMoveAngleYaw; o.oBehParams = cID end)
						end
						obj_mark_for_deletion(o)
					end
					o = obj_get_next_with_same_behavior_id(o)
				end
			end
			oBox = obj_get_next_with_same_behavior_id(oBox)
		end
	end)
	]]

	-- Special thanks to Coolio for suggesting this change!
	local capObj, copyID, capID = nil, 0, 0
	hook_event(HOOK_ON_OBJECT_LOAD, function (o)
		local isWingCap = obj_has_behavior_id(o, id_bhvWingCap) ~= 0
		local isMetalCap = obj_has_behavior_id(o, id_bhvMetalCap) ~= 0
		local isVanishCap = obj_has_behavior_id(o, id_bhvVanishCap) ~= 0
		if capObj and obj_has_behavior_id(o, id_bhvWhitePuffExplosion) ~= 0 then
			local m = gMarioStates[network_local_index_from_global(capObj.globalPlayerIndex)]
			if not is_moveset_off() and obj_get_model_id_extended(capObj) == capID then
				if m.playerIndex == 0 then
					spawn_sync_object(id_bhvKirbyAbilityStar_JJJ, E_MODEL_ABILITY_STAR, capObj.oPosX, capObj.oPosY, capObj.oPosZ, function (o) o.oMoveAngleYaw = capObj.oMoveAngleYaw; o.oBehParams = copyID end)
				end
				obj_mark_for_deletion(capObj)
			end
			capObj, copyID, capID = nil, 0, 0
		elseif isWingCap or isMetalCap or isVanishCap then
			capObj = o
			if isWingCap then
				copyID, capID = KIRBY_COPY_ANGEL, kirbyCaps.wing
			elseif isMetalCap then
				copyID, capID = KIRBY_COPY_STEEL, kirbyCaps.metal
			else
				copyID, capID = KIRBY_COPY_GHOST, kirbyCaps.normal
			end
		end
	end)

	hook_event(HOOK_OBJECT_SET_MODEL, function (o, model, extendedModel, charNum) 
		local m = gMarioStates[0]
		local currChar = charSelect.character_get_current_number()
		if currChar == kirbyCharID then
			local mC = m.character
			local model = obj_get_model_id_extended(o)
			local isNormalCap = obj_has_behavior_id(o, id_bhvNormalCap) ~= 0
			local isWingCap = obj_has_behavior_id(o, id_bhvWingCap) ~= 0
			local isMetalCap = obj_has_behavior_id(o, id_bhvMetalCap) ~= 0
			local isVanishCap = obj_has_behavior_id(o, id_bhvVanishCap) ~= 0
			if is_moveset_off() then
				if isNormalCap and mC.capModelId == model then
					obj_mark_for_deletion(o) -- DELETE NORMAL CAP!
					return
				elseif isWingCap or isMetalCap or isVanishCap then
					smlua_anim_util_set_animation(o, "ANIM_KIRBY_CAP_LOOP")
					obj_set_billboard(o)
				end
			end
		end
	end)

	hook_event(HOOK_MARIO_UPDATE, function (m)
		local idx = m.playerIndex

		local modelId = charSelect.character_get_current_number(idx)
		if idx == 0 then
			if is_moveset_off() and gPlayerSyncTable[0].kirbyCopyAbility_JJJ ~= 0 then kirby_remove_ability(m) end
			if not (m.action == ACT_CREDITS_CUTSCENE or m.action == ACT_END_WAVING_CUTSCENE) then
				if modelId == kirbyCharID then
					if gPlayerSyncTable[0].hasAddedHatFromKirby_JJJ and (m.flags & MARIO_CAP_ON_HEAD) == 0 then
						m.flags = MARIO_CAP_ON_HEAD | MARIO_NORMAL_CAP
						m.cap = MARIO_CAP_ON_HEAD
						gPlayerSyncTable[0].hasAddedHatFromKirby_JJJ = false
					end
				elseif modelId == dededeCharID then
					-- For removing sound effects in Dedede's exit land.
					if m.marioObj.header.gfx.animInfo.animID == CHAR_ANIM_TAKE_CAP_OFF_THEN_ON then
						m.actionState = 2
					end
				else
					gPlayerSyncTable[0].hasAddedHatFromKirby_JJJ = true
				end
			end
		end

		if m.action == ACT_KIRBY_INHALE and m.actionTimer <= 1 then
			spawn_sync_object(id_bhvKirbyInhale_JJJ, E_MODEL_KIRBY_VORTEX, m.pos.x, m.pos.y + 25, m.pos.z, function(o) o.parentObj = m.marioObj end)
		end
		
		if modelId == kirbyCharID or modelId == dededeCharID then
			-- Same code from Splatidols 64, with minor tweaks.
			local nearestCourseExitKey = obj_get_nearest_object_with_behavior_id(m.marioObj, id_bhvBowserKeyCourseExit)
			if nearestCourseExitKey and (nearestCourseExitKey.oPosX == m.pos.x and nearestCourseExitKey.oPosY == m.pos.y and nearestCourseExitKey.oPosZ == m.pos.z) and m.marioObj.header.gfx.animInfo.animID == CHAR_ANIM_THROW_CATCH_KEY then
				m.actionState = 2
				obj_mark_for_deletion(nearestCourseExitKey)
			end
		
			if not is_moveset_off() and m.health < 0x100 and m.action ~= ACT_KIRBY_DEATH and m.action ~= ACT_BUBBLED and m.healCounter <= 0 then
				return set_mario_action(m, ACT_KIRBY_DEATH, 0)
			end
		
			if m.action ~= ACT_SQUISHED and m.action ~= ACT_BBH_ENTER_SPIN and m.squishTimer == 0 and ((m.marioObj.header.gfx.scale.x == 1 and m.marioObj.header.gfx.scale.z == 1) or (m.action == ACT_CROUCHING or m.action == ACT_START_CROUCHING or m.action == ACT_CROUCH_SLIDE)) then
				local currChar = charSelect.character_get_current_number(idx)
				local isKirbyStretching = m.action == ACT_EXIT_LAND_SAVE_DIALOG and currChar == kirbyCharID and m.marioObj.header.gfx.animInfo.animID ~= CHAR_ANIM_GENERAL_LAND
				local toScale = 1000

				if m.action == ACT_JUMP_LAND or m.action == ACT_FREEFALL_LAND then
					toScale = 500
				elseif m.action == ACT_START_CROUCHING or m.action == ACT_CROUCHING or m.action == ACT_CROUCH_SLIDE or m.action == ACT_KIRBY_SLIDE or m.action == ACT_SLIDE_KICK_SLIDE or m.action == ACT_CROUCH_SLIDE or m.action == ACT_JUMP_LAND
					 or (isKirbyStretching and (m.marioObj.header.gfx.animInfo.animFrame >= 28 and m.marioObj.header.gfx.animInfo.animFrame < 34)) or m.action == ACT_LONG_JUMP_LAND then
					toScale = 625 + (currChar == dededeCharID and 225 or 0)
				elseif m.action == ACT_FORWARD_ROLLOUT then
					toScale = 900
				elseif (m.action == ACT_JUMP and m.vel.y > 0) or (m.action == ACT_KIRBY_PUFF and m.vel.y > 0) or m.action == ACT_KIRBY_DODGE then
					toScale = 1100 - (currChar == dededeCharID and 50 or 0)
				elseif m.action == ACT_KIRBY_INHALE or (isKirbyStretching and m.marioObj.header.gfx.animInfo.animID ~= CHAR_ANIM_THROW_CATCH_KEY and (m.marioObj.header.gfx.animInfo.animFrame > 10 and m.marioObj.header.gfx.animInfo.animFrame < 28)) then
					toScale = 1200 - (currChar == dededeCharID and 100 or 0)
				elseif m.action == ACT_JUMP_KICK and m.marioObj.header.gfx.animInfo.animFrame < 2 then
					toScale = 1300 - (currChar == dededeCharID and 100 or 0)
				end
				
				local scaleSpeed = ((m.action == ACT_CROUCHING or m.action == ACT_CROUCH_SLIDE) and 0.85) or ((m.pos.y == m.floorHeight or (m.action == ACT_KIRBY_DODGE and m.vel.y > 0)) and 0.4) or 0.05
				gPlayerSyncTable[idx].kirbyScaleY = math.lerp(gPlayerSyncTable[idx].kirbyScaleY, toScale, scaleSpeed)
				m.marioObj.header.gfx.scale.y = gPlayerSyncTable[idx].kirbyScaleY / 1000
				
				if m.action == ACT_START_CROUCHING then
					m.marioObj.header.gfx.scale.x = 0.75
					m.marioObj.header.gfx.scale.z = 0.75
				elseif m.action == ACT_CROUCHING or m.action == ACT_CROUCH_SLIDE then
					local toScale = currChar == dededeCharID and 1.1 or 1.5
					m.marioObj.header.gfx.scale.x = math.lerp(m.marioObj.header.gfx.scale.x, toScale, 0.85)
					m.marioObj.header.gfx.scale.z = math.lerp(m.marioObj.header.gfx.scale.z, toScale, 0.85)
				end
			else
				gPlayerSyncTable[idx].kirbyScaleY = 1000
			end
		end
	end)

	charSelect.character_hook_moveset(kirbyCharID, HOOK_BEFORE_PHYS_STEP, function (m, stepType)
		if m.action == ACT_WATER_JUMP or m.action == ACT_LONG_JUMP or m.action == ACT_BUBBLED or (m.action & ACT_FLAG_INVULNERABLE) ~= 0 or (m.action & ACT_FLAG_INTANGIBLE) ~= 0 then return end
	
		local hR = call_kirby_copy_hook(m.playerIndex, HOOK_BEFORE_PHYS_STEP, m, HOOK_BEFORE_PHYS_STEP)
		if hR ~= nil then
			return hR
		end

		--local hScale, vScale = (m.action & ACT_FLAG_MOVING) ~= 0 and 1.1 or 1.0, 1.0 -- Make Kirby 20% faster.
		local hScale, vScale = 1.0, 1.0
		
		if gPlayerSyncTable[m.playerIndex].kirbyMouthCounter_JJJ ~= 0 then
			if (m.action & ACT_FLAG_SWIMMING) ~= 0 then
				m.pos.y = m.pos.y - 5.5
				if m.vel.y > 0 then
					vScale = vScale * 0.5
				end
				hScale = hScale * 0.6
			else
				if (m.action & ACT_FLAG_MOVING) ~= 0 then
					hScale = hScale * 0.75
				elseif m.action & ACT_FLAG_AIR ~= 0 and m.vel.y > 0 then
					vScale = vScale * 0.95
				end
			end
		end
		
		m.vel.x = m.vel.x * hScale
		m.vel.y = m.vel.y * vScale
		m.vel.z = m.vel.z * hScale

	end)

	function action_value_to_string(action)
		for k, v in pairs(_G) do
			if v == action then
				return k
			end
		end
		return tostring(action)
	end
	
	hook_event(HOOK_ALLOW_INTERACT, function (m, o, intType)
		local p = gPlayerSyncTable[m.playerIndex]

		-- Piece of code I found on "Coop Central" by "@.kristy.", originally from Sonic Rebooted which, before that, was from Pasta Castle.
		if m.action == ACT_KIRBY_INHALE or m.action == ACT_DEDEDE_DIVE_SLIDE then
			local facingDYaw = m.faceAngle.y - o.oMoveAngleYaw
            local bowserHoldCond = facingDYaw >= -0x5555 and facingDYaw <= 0x5555

			if (intType & (INTERACT_GRABBABLE) ~= 0) and o.oInteractionSubtype & (INT_SUBTYPE_NOT_GRABBABLE) == 0
			 and not (obj_has_behavior_id(o, id_bhvBobomb) ~= 0
			 or (obj_has_behavior_id(o, id_bhvBowser) ~= 0 and not bowserHoldCond)
			 or (obj_has_behavior_id(o, id_bhvUkiki) ~= 0 and o.oBehParams2ndByte == UKIKI_CAP)) then
				m.interactObj = o
				m.input = m.input | INPUT_INTERACT_OBJ_GRABBABLE
				if o.oSyncID ~= 0 then
					network_send_object(o, true)
				end
			end
		end

		local currChar = charSelect.character_get_current_number()

		-- Break blocks!
		if currChar == kirbyCharID or currChar == dededeCharID then
			if (m.action == ACT_SLIDE_KICK_SLIDE or m.action == ACT_KIRBY_SLIDE or m.action == ACT_SLIDE_KICK
			 or (m.action == ACT_FORWARD_ROLLOUT and m.prevAction == ACT_SLIDE_KICK_SLIDE)) then
				if obj_has_behavior_id(o, id_bhvBreakableBoxSmall) ~= 0 then
					o.oHeldState = 0
					o.oBreakableBoxSmallReleased = 1
					o.oFlags = o.oFlags & ~0x08
					o.oAction = 0
					o.oInteractStatus = o.oInteractStatus | (ATTACK_KICK_OR_TRIP | INT_STATUS_INTERACTED | INT_STATUS_WAS_ATTACKED | INT_STATUS_STOP_RIDING)
				end
				if obj_has_behavior_id(o, id_bhvBreakableBox) ~= 0 then
					o.oInteractStatus = o.oInteractStatus | (INT_STATUS_INTERACTED | INT_STATUS_WAS_ATTACKED)
				end
			end
			
			if currChar == kirbyCharID then
				local hR = call_kirby_copy_hook(m.playerIndex, HOOK_ALLOW_INTERACT, m, o, intType)
				if hR ~= nil then
					return hR
				end
			end
		end
		
		if m.playerIndex ~= 0 then return end
		
		local oUpdated = false
		
		if currChar == kirbyCharID and not is_moveset_off() then
			if get_mario_cap_flag(o) ~= 0 then
				if obj_has_behavior_id(o, id_bhvWingCap) ~= 0 then
					p.kirbyCopyAbility_JJJ = KIRBY_COPY_ANGEL
					--m.flags = m.flags | MARIO_WING_CAP
				elseif obj_has_behavior_id(o, id_bhvMetalCap) ~= 0 then
					p.kirbyCopyAbility_JJJ = KIRBY_COPY_STEEL
					--m.flags = m.flags | MARIO_METAL_CAP
				elseif obj_has_behavior_id(o, id_bhvVanishCap) ~= 0 then
					p.kirbyCopyAbility_JJJ = KIRBY_COPY_GHOST
					--m.flags = m.flags | MARIO_VANISH_CAP
				end
				obj_mark_for_deletion(o)
				return false
			end
		elseif (currChar == kirbyCharID and is_moveset_off()) or currChar == dededeCharID then
			local capFlag = get_mario_cap_flag(o)
			--if (currChar ~= dededeCharID or not is_moveset_off()) and capFlag ~= 0 and m.action ~= ACT_GETTING_BLOWN and (capFlag ~= MARIO_NORMAL_CAP or gBehaviorValues.MultipleCapCollection == 0) then
			if capFlag ~= 0 and m.action ~= ACT_GETTING_BLOWN and (capFlag ~= MARIO_NORMAL_CAP or gBehaviorValues.MultipleCapCollection == 0) then
				if is_moveset_off() then
					play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
       				play_character_sound(m, CHAR_SOUND_HERE_WE_GO)
				end
				local capMusic, capTime = 0, 0
				m.interactObj = o
        		o.oInteractStatus = INT_STATUS_INTERACTED

				m.flags = m.flags & ~MARIO_CAP_ON_HEAD & ~MARIO_CAP_IN_HAND
				m.flags = m.flags | capFlag
				if capFlag == MARIO_VANISH_CAP then
					capTime = gLevelValues.vanishCapDuration
					capMusic = (4 << 8) | gLevelValues.vanishCapSequence
				elseif capFlag == MARIO_METAL_CAP then
					capTime = gLevelValues.vanishCapDuration
					capMusic = (4 << 8) | gLevelValues.metalCapSequence
				elseif capFlag == MARIO_WING_CAP then
					capTime = gLevelValues.wingCapDuration
					capMusic = (4 << 8) | gLevelValues.wingCapSequence
				elseif capFlag == MARIO_NORMAL_CAP then
					m.cap = 0
				end
				m.flags = m.flags | MARIO_CAP_ON_HEAD
				if capTime > m.capTimer then m.capTimer = capTime end
				if capMusic ~= 0 then play_cap_music(capMusic) end
				drop_and_set_mario_action(m, ACT_PUTTING_ON_CAP, 0)
				--obj_mark_for_deletion(o)
				return false
			--elseif is_moveset_off() and currChar == kirbyCharID then
				--djui_chat_message_create("s")
			end
		end

		if currChar == kirbyCharID then
			if (obj_has_behavior_id(o,id_bhvKlepto) ~= 0) and (m.cap == SAVE_FLAG_CAP_ON_KLEPTO) then
				m.cap = MARIO_CAP_ON_HEAD
				o.oAnimState = KLEPTO_ANIM_STATE_HOLDING_NOTHING
				o.oAction = KLEPTO_ACT_WAIT_FOR_MARIO
				oUpdated = true
			end
		end
		
		if oUpdated then
			network_send_object(o, true)
		end
	end)
	
	hook_event(HOOK_BEFORE_MARIO_UPDATE, function (m) -- Code by Baconator2558, meant to use one idle animation instead of three.
		local currChar = charSelect.character_get_current_number(m.playerIndex)
		if currChar == kirbyCharID or currChar == dededeCharID then if (m.action == ACT_IDLE) then m.actionState = 0 end end
	end)
	
	hook_event(HOOK_ON_WARP, function (type, levelNum, areaIdx, nodeId, arg)
		local p = gPlayerSyncTable[0]
		p.kirbyFallTimer_JJJ = 0
		p.kirbyPuffCeiling_JJJ = 0
		p.kirbyHasMovedStick_JJJ = false
		p.kirbyForwardVel = 0
		p.kirbyVelX = 0
		p.kirbyVelY = 0
		p.kirbyVelZ = 0
		p.kirbyPuffTimer_JJJ = 0
		p.kirbyHasPuffed_JJJ = false
		p.kirbyDodgeStick = false
		p.kirbyDodgeX = 0
		p.kirbyDodgeY = 0
		p.kirbyMouthCounter_JJJ = 0
		p.kirbyScaleY = 1000
		p.kirbyMouthState = 0
		p.kirbySlideTimer = 0
		p.kirbySlideCount = 0
		p.kirbyToAbility = 0
		p.dededeIsHammer_JJJ = false
		if p.hasKirbyDied then
			disable_time_stop()
			camera_unfreeze()
			p.hasKirbyDied = false
		end
		audio_sample_stop(KIRBY_SOUND_INHALE) -- Added to prevent the inhale sound from playing outside a level forever.
		audio_sample_stop(DEDEDE_SOUND_INHALE)
	end)

	local TEX_CIRCLE_TRANS = get_texture_info("texture_transition_circle_half")
	local TEX_ABILITY_BASE = get_texture_info("KirbyDX_CopyAbilityBase")

	local abilityY, abilityIndex = 240, 0
	local oPos, abilityStarPos = gVec3fZero(), gVec3fZero()
	hook_event(HOOK_ON_HUD_RENDER_BEHIND, function ()
		local currChar = charSelect.character_get_current_number()
		local m = gMarioStates[0]

		djui_hud_set_resolution(RESOLUTION_N64)
		local o = obj_get_first_with_behavior_id(id_bhvKirbyAbilityStar_JJJ)
		while o do
			local kH = kirbyAbilityHooks[o.oBehParams]
			if kH and kH.icon then
				oPos = {x = o.oPosX, y = o.oPosY + 55, z = o.oPosZ}
				local size = math.max((1460/-o.header.gfx.cameraToObject.z) * 0.5, 0)
				local alpha = math.min(math.ceil(size * 255), 255)
				djui_hud_world_pos_to_screen_pos(oPos, abilityStarPos)
				djui_hud_set_color(kH.color and kH.color.r or 255, kH.color and kH.color.g or 255, kH.color and kH.color.b or 255, alpha)
				djui_hud_render_texture(kH.icon, abilityStarPos.x - (16 * size), abilityStarPos.y - (16 * size), size, size)
			end
			o = obj_get_next_with_same_behavior_id(o)
		end

		if m.action == ACT_KIRBY_DEATH and is_transition_playing() then
			if not mario_can_bubble(m) then
				local START_TIMER, END_TIMER = 28, 43
				local alpha = math.clamp((deathTimer - START_TIMER) / (END_TIMER - START_TIMER), 0, 1)

				djui_hud_set_color(0, 0, 0, 255 * alpha)
				djui_hud_render_rect(0, 0, djui_hud_get_screen_width(), djui_hud_get_screen_height())
			end
			deathTimer = deathTimer + 1
		elseif m.action == ACT_KIRBY_POWERUP then
			local alpha = math.clamp(m.actionTimer < 3 and (m.actionTimer / 3) or (1 - ((m.actionTimer - 18) / 9)), 0, 1)
			djui_hud_set_color(0, 0, 0, 85 * alpha)

			local worldPos = {x = 0, y = 0, z = 0}
			djui_hud_world_pos_to_screen_pos({x = m.pos.x, y = m.pos.y + 78 + (currChar == dededeCharID and 50 or 0), z = m.pos.z}, worldPos)

			local nonFloorScale = (math.max(-worldPos.z, 0) / 625)
			local calculatedScale = ((0.67^nonFloorScale) * 5.5) - 0.45
			local desiredScale = calculatedScale * (currChar == dededeCharID and 1.5 or 1)

			local x = worldPos.x
			local y = worldPos.y - ((TEX_CIRCLE_TRANS.height / 2) * desiredScale)
			
			local w, h = TEX_CIRCLE_TRANS.width * desiredScale, TEX_CIRCLE_TRANS.height * desiredScale
			djui_hud_render_rect(0, 0, djui_hud_get_screen_width(), y)
			djui_hud_render_rect(0, y, x - w, 50 * djui_hud_get_screen_height())
			djui_hud_render_rect(x + w, y, djui_hud_get_screen_width(), 50 * djui_hud_get_screen_height())
			djui_hud_render_rect(x - w, y + h, w * 2, djui_hud_get_screen_height())

			djui_hud_render_texture(TEX_CIRCLE_TRANS, x, y, -desiredScale, desiredScale)
			djui_hud_render_texture(TEX_CIRCLE_TRANS, x, y, desiredScale, desiredScale)
		else
			deathTimer = 0
		end

		local isHUDHidden = hud_is_hidden() or (hud_get_value(HUD_DISPLAY_FLAGS) & HUD_DISPLAY_FLAG_LIVES) == 0 or gHudDisplay.flags == HUD_DISPLAY_NONE
		if currChar == kirbyCharID and not isHUDHidden then
			djui_hud_set_color(255, 255, 255, 255)
			djui_hud_render_texture(TEX_ABILITY_BASE, 22, abilityY, 1, 1)
			local kH = kirbyAbilityHooks[abilityIndex]
			if kH and kH.icon then
				djui_hud_set_color(kH.color and kH.color.r or 255, kH.color and kH.color.g or 255, kH.color and kH.color.b or 255, 255)
				djui_hud_render_texture(kH.icon, 22, abilityY + 16, 1, 1)
			end
			if gPlayerSyncTable[0].kirbyCopyAbility_JJJ ~= 0 then
				abilityIndex = gPlayerSyncTable[0].kirbyCopyAbility_JJJ
				if abilityY >= 240 then abilityY = 145 end
				local speed = math.max((169 - abilityY) * 0.5, 2)
				abilityY = math.min(abilityY + speed, 169)
			else
				abilityY = math.min(abilityY + 20, 240)
			end
		end

		djui_hud_set_color(255, 255, 255, 255)
	end)
end

