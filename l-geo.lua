-- This file defines GeoFunctions used in "Kirby Deluxe!"

if incompatibilityCond then return 0 end

function dededeSpark_JJJ(node, matStackIndex)
	local switchCase = cast_graph_node(node)
	local o = geo_get_current_object()
	switchCase.selectedCase = math.round(o.oTimer / 4)
end

function dededeCap_JJJ(node, matStackIndex)
	local switchCase = cast_graph_node(node)
	local o = geo_get_current_object()

	local behValue = get_id_from_behavior(o.behavior)
	if behValue == id_bhvNormalCap then
		switchCase.selectedCase = 1
	else
		switchCase.selectedCase = 0
	end
end

function kirbyWing_JJJ(node, matStackIndex)
	local leftWing = node.next
	local rightWing = node.next.next
	local ringWing = node.next.next.next
	local bodyState = geo_get_body_state()
	local m = geo_get_mario_state()
	
	if not (leftWing and rightWing and ringWing and bodyState and m) or (not is_moveset_off() and m.action == ACT_END_PEACH_CUTSCENE) then return end

	if bodyState.capState & 2 ~= 0 then
		leftWing.flags = leftWing.flags | GRAPH_RENDER_ACTIVE
		rightWing.flags = rightWing.flags | GRAPH_RENDER_ACTIVE
		ringWing.flags = ringWing.flags | GRAPH_RENDER_ACTIVE
	else
		leftWing.flags = leftWing.flags & ~GRAPH_RENDER_ACTIVE
		rightWing.flags = rightWing.flags & ~GRAPH_RENDER_ACTIVE
		ringWing.flags = ringWing.flags & ~GRAPH_RENDER_ACTIVE
	end
end

function dededeCapEffect_JJJ(node, matStackIndex) -- Function meant to give Dedede a unique model for when he gets shocked.
	local switchCase = cast_graph_node(node)
	local bodyState = geo_get_body_state()
	local m = geo_get_mario_state()

	local toSelect = bodyState.modelState >> 8
	if (toSelect == 2 or toSelect == 3) and (m.action == ACT_SHOCKED or m.action == ACT_WATER_SHOCKED) then
		toSelect = 4
	end
	switchCase.selectedCase = toSelect
end

function dededeHammer_JJJ(node, matStackIndex)
	local asSwitchNode = cast_graph_node(node)
	local m = geo_get_mario_state()

	local id = m.marioObj.header.gfx.animInfo.animID
	local frame = m.marioObj.header.gfx.animInfo.animFrame
	local hammerCond = gPlayerSyncTable[m.playerIndex].dededeIsHammer_JJJ 

	local isHoldingHammer = (hammerCond
							or (m.action == ACT_DEDEDE_HAMMER_DOWN and (hammerCond or frame < 14))
							or m.action == ACT_DEDEDE_HAMMER_SPIN or (m.action == ACT_DEDEDE_DIZZY and frame <= 46) or m.action == ACT_DEDEDE_HAMMER_AIR
							or id == CHAR_ANIM_GROUND_POUND or id == CHAR_ANIM_TRIPLE_JUMP_GROUND_POUND
							or id == CHAR_ANIM_START_GROUND_POUND or (id == CHAR_ANIM_GROUND_POUND_LANDING and frame <= 5)
							--or (m.action == ACT_KIRBY_POWERUP and frame >= 12 and frame <= 33)
							or (id == MARIO_ANIM_PUT_CAP_ON and frame >= 12 and frame <= 33)
							or ((id == CHAR_ANIM_TAKE_CAP_OFF_THEN_ON or id == CHAR_ANIM_MISSING_CAP) and frame >= 12 and frame < 65)
							or (id == CHAR_ANIM_START_CROUCHING or id == CHAR_ANIM_CROUCHING or id == CHAR_ANIM_STOP_CROUCHING
							or id == CHAR_ANIM_CROUCH_FROM_FAST_LONGJUMP or id == CHAR_ANIM_CROUCH_FROM_SLOW_LONGJUMP)
							or id == CHAR_ANIM_DEDEDE_GORDO or (id == CHAR_ANIM_DEDEDE_GORDO_FLIP and frame <= 17)
							or (id == CHAR_ANIM_KIRBY_DANCE_KEY and (frame < 72 or frame > 104))
							or m.action == ACT_KIRBY_AIRRIDE_SPIN
							) and not (id == CHAR_ANIM_SIDESTEP_LEFT or id == CHAR_ANIM_SIDESTEP_RIGHT or (id == CHAR_ANIM_GROUND_POUND_LANDING and frame > 5)
							or (m.prevAction == ACT_GROUND_POUND_LAND and id == CHAR_ANIM_STOP_SLIDE)
							or ((m.action & ACT_FLAG_RIDING_SHELL) ~= 0 and hammerCond and m.action ~= ACT_KIRBY_AIRRIDE_SPIN))
							

	local isStoringHammer = m.action == ACT_KIRBY_JUMBO_STAR or (m.action & ACT_FLAG_METAL_WATER) ~= 0
							--or (m.action == ACT_KIRBY_POWERUP and frame < 12)
							or (id == MARIO_ANIM_PUT_CAP_ON and frame < 12)
							or ((id == CHAR_ANIM_TAKE_CAP_OFF_THEN_ON or id == CHAR_ANIM_MISSING_CAP) and frame < 12)
							or (hammerCond and (id == CHAR_ANIM_SKID_ON_GROUND
							or id == CHAR_ANIM_TURNING_PART1 or (id == CHAR_ANIM_TURNING_PART2 and frame < 3) or (m.prevAction == ACT_GROUND_POUND_LAND and id == CHAR_ANIM_STOP_SLIDE)
							or id == CHAR_ANIM_SIDESTEP_LEFT or id == CHAR_ANIM_SIDESTEP_RIGHT or (id == CHAR_ANIM_GROUND_POUND_LANDING and frame > 5)))
							or (id == CHAR_ANIM_KIRBY_DANCE_KEY and (frame >= 72 and frame <= 104))
							or ((m.action & ACT_FLAG_RIDING_SHELL) ~= 0 and hammerCond and m.action ~= ACT_KIRBY_AIRRIDE_SPIN)
							

	if asSwitchNode.parameter == 1 then -- Hand
		asSwitchNode.selectedCase = isHoldingHammer and 1 or 0
	else -- Back
		local hammer = node.next
		if isStoringHammer then
			hammer.flags = hammer.flags | GRAPH_RENDER_ACTIVE
		else
			hammer.flags = hammer.flags & ~GRAPH_RENDER_ACTIVE
		end
	end
end

function dededePartner_JJJ(node, matStackIndex)
	local asSwitchNode = cast_graph_node(node)
	local bodyState = geo_get_body_state()

	local m = geo_get_mario_state()
	if (not is_moveset_off() and m.action == ACT_END_PEACH_CUTSCENE) or m.action == ACT_TELEPORT_FADE_IN or m.action == ACT_TELEPORT_FADE_OUT then
		asSwitchNode.selectedCase = 2
		return
	end

	if bodyState.capState & 2 ~= 0 then -- Bronto Burt
		asSwitchNode.selectedCase = 0
	elseif bodyState.modelState >> 8 == 1 or bodyState.modelState >> 8 == 3 then -- Kabu
		asSwitchNode.selectedCase = 1
	else
		asSwitchNode.selectedCase = 2
	end
end

hook_event(HOOK_MARIO_UPDATE, function(m) if m.playerIndex ~= 0 then return end gPlayerSyncTable[m.playerIndex].kirbyAltCostume = charSelect.character_get_current_costume(m.playerIndex) end)

function kirbyAbilityHat_JJJ(node, matStackIndex)
	local m = geo_get_mario_state()

	local copyHat = node.next
	copyHat.flags = copyHat.flags | GRAPH_RENDER_ACTIVE
	if (m.action & ACT_FLAG_SWIMMING) ~= 0 and m.pos.y < m.waterLevel - 100 then
		copyHat.flags = copyHat.flags & ~GRAPH_RENDER_ACTIVE
	end
end

function kirbyMetalBall_JJJ(node, matStackIndex)
	local asSwitchNode = cast_graph_node(node)
	local m = geo_get_mario_state()
	asSwitchNode.selectedCase = 0

	local currName = smlua_anim_util_get_current_animation_name(m.marioObj)
	if currName == "KIRBY_METAL_ROLL" or currName == "KIRBY_METAL_ROLL_BACK" then
		asSwitchNode.selectedCase = 1
	end
end

function kirbyWingAbility_JJJ(node, matStackIndex)
	local asNode = cast_graph_node(node)
	local rotNode = cast_graph_node(node.next)
	local scaleNode = cast_graph_node(node.next.children)

	local m = geo_get_mario_state()
	local bodyState = geo_get_body_state()
	local p = gPlayerSyncTable[m.playerIndex]

	local scale = (m.action == ACT_FLYING or bodyState.wingFlutter ~= 0
	or ((m.action == ACT_FREEFALL or (m.action == ACT_GROUND_POUND and m.prevAction == ACT_FLYING)) and p.kirbyIsAbilityAction)) and 1 or 0.575
	scaleNode.scale = math.lerp(scaleNode.scale, scale, 0.375)

	local rotX = 0
	if m.action == ACT_FLYING or bodyState.wingFlutter ~= 0 or (m.action == ACT_GROUND_POUND and m.prevAction == ACT_FLYING and p.kirbyIsAbilityAction) then
		if bodyState.wingFlutter == 0 then
			rotX = (coss((get_area_update_counter() & 0xFF) << 13) + 1) * 8192
		else
			rotX = (coss((get_area_update_counter() & 7) << 13) + 1) * 5120
		end
	elseif m.action == ACT_FREEFALL and m.vel.y > 0 and ((asNode.parameter == 1 and rotNode.rotation.x < 8000) or (asNode.parameter == 0 and rotNode.rotation.x > -8000)) then
		rotX = 25000
		rotNode.rotation.x = asNode.parameter == 1 and rotX or -rotX
	end
	rotNode.rotation.x = approach_s16_symmetric(rotNode.rotation.x, asNode.parameter == 1 and rotX or -rotX, 8000)
end

function kirbyWater_JJJ(node, matStackIndex)
	local asSwitchNode = cast_graph_node(node)
	local m = geo_get_mario_state()

	asSwitchNode.selectedCase = 0
	local trueWaterLevel = m.waterLevel - 100
	if not is_moveset_off() and (m.action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED
	 and ((asSwitchNode.parameter == 0 and m.pos.y >= trueWaterLevel) or
	      (asSwitchNode.parameter == 1 and m.pos.y <  trueWaterLevel)) then
		asSwitchNode.selectedCase = 1
	end
end

function kirbyClassic_JJJ(node, matStackIndex)
	local asSwitchNode = cast_graph_node(node)
	local m = geo_get_mario_state()

	asSwitchNode.selectedCase = gPlayerSyncTable[m.playerIndex].kirbyAltCostume - 1
end

function kirbyInhale_JJJ(node, matStackIndex)
	local asSwitchNode = cast_graph_node(node)
	local m = geo_get_mario_state()
	if not (m and asSwitchNode) then return end
	
	local idx = m.playerIndex
	local toNode = 0
	if m.action == ACT_KIRBY_INHALE or (m.action == ACT_JUMP_KICK and m.marioObj.header.gfx.animInfo.animFrame < 10) or (m.action == ACT_WATER_PUNCH and m.marioObj.header.gfx.animInfo.animFrame < 5) then
		toNode = 1
	elseif gPlayerSyncTable[idx].kirbyMouthCounter_JJJ ~= 0 or m.action == ACT_KIRBY_PUFF then
		toNode = 2
	end
	asSwitchNode.selectedCase = toNode
end

local function run_func_or_get_var(x, ...) if type(x) == "function" then return x(...) else return x end end
function kirbyMouth_JJJ(node, matStackIndex)
	local asSwitchNode = cast_graph_node(node)
	
	local m = geo_get_mario_state()
	local idx = m.playerIndex
	local modelId = charSelect.character_get_current_number(idx)

	local charTable = modelId == kirbyCharID and kirbyAnims or dededeAnims
	local animInfo = m.marioObj.header.gfx.animInfo
	local setMouthState = 0
	local mouthState = charTable.mouth and run_func_or_get_var(charTable.mouth[animInfo.animID], m, animInfo.animFrame)
	
	if mouthState then
		setMouthState = mouthState
	end

	-- Classic Kirby Check
	if modelId == kirbyCharID and (setMouthState == 2 or setMouthState == 3) and gPlayerSyncTable[m.playerIndex].kirbyAltCostume == 2 then
		setMouthState = setMouthState + 4
	end

	asSwitchNode.selectedCase = setMouthState
end

function kirbyEyes_JJJ(node, matStackIndex)
	local switchCase = cast_graph_node(node)
	local bodyState = geo_get_body_state()
	local m = geo_get_mario_state()
	local marioBlinkAnimation = {1, 2, 1, 0, 1, 2, 1}

	if bodyState.eyeState == 0 then
		local blinkFrame = ((switchCase.parameter * 32 + (get_area_update_counter() + m.playerIndex * 32)) >> 1) & 31
		if blinkFrame <= 7 then
			switchCase.selectedCase = marioBlinkAnimation[blinkFrame] or 0
		else
			switchCase.selectedCase = 0
		end
	else
		switchCase.selectedCase = bodyState.eyeState - 1
	end

	if gPlayerSyncTable[m.playerIndex].kirbyAltCostume == 2 then
		switchCase.selectedCase = switchCase.selectedCase + 12
	end
end