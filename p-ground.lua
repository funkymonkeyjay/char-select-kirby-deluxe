if incompatibilityCond then return 0 end

ACT_KIRBY_INHALE = allocate_mario_action(ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION | ACT_FLAG_CONTROL_JUMP_HEIGHT)
ACT_KIRBY_DODGE = allocate_mario_action(ACT_FLAG_AIR | ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION | ACT_FLAG_CONTROL_JUMP_HEIGHT)
ACT_KIRBY_HELLO = allocate_mario_action(ACT_GROUP_AUTOMATIC | ACT_FLAG_STATIONARY)
ACT_BEING_INHALED = allocate_mario_action(ACT_FLAG_AIR | ACT_FLAG_INTANGIBLE)

function act_kirby_hello(m)
    if m.actionTimer == 0 then
		if gPlayerSyncTable[m.playerIndex].kirbyMouthCounter_JJJ == 0 then
			play_character_sound(m, CHAR_SOUND_HELLO)
		else
			play_character_sound(m, CHAR_SOUND_HOOHOO)
		end
		set_mario_animation(m, CHAR_ANIM_KIRBY_HELLO)
        mario_set_forward_vel(m, 0.0)
		--kirby_remove_ability(m) -- Function that removes all abilities and spawns an ability essence object
		m.actionTimer = 1
    elseif m.input & (INPUT_NONZERO_ANALOG | INPUT_A_PRESSED | INPUT_B_PRESSED | INPUT_Z_PRESSED) ~= 0 or is_anim_at_end(m) ~= 0 then
		return set_mario_action(m, ACT_IDLE, 0)
    end
    perform_ground_step(m)
end

hook_mario_action(ACT_KIRBY_HELLO, act_kirby_hello)

local intendedYaw = 0
function act_kirby_dodge(m)
	local idx = m.playerIndex

	if (m.controller.buttonDown & B_BUTTON) ~= 0 then
		m.faceAngle.y = m.intendedYaw
		m.vel.y, m.forwardVel = 0, 0
		return set_mario_action(m, ACT_KIRBY_INHALE, 0)
	end

	if m.actionTimer == 0 then
		queue_rumble_data_mario(m, 1, 2)
		local toAnim
		local stickY = coss(m.intendedYaw - m.faceAngle.y)
		local stickX = sins(m.intendedYaw - m.faceAngle.y)
		if stickY > 0 then
			toAnim = CHAR_ANIM_KIRBY_DODGE_FRONT
		else
			toAnim = CHAR_ANIM_KIRBY_DODGE_BACK
		end
		if stickX > 0.625 then
			toAnim = CHAR_ANIM_KIRBY_DODGE_LEFT
		elseif stickX < -0.625 then
			toAnim = CHAR_ANIM_KIRBY_DODGE_RIGHT
		end
		set_mario_animation(m, toAnim)
	elseif m.actionState == 0 and m.marioObj.header.gfx.animInfo.animFrame == 2 then
		play_sound(SOUND_ACTION_SPIN, m.marioObj.header.gfx.cameraToObject)
	end

	local animID = m.marioObj.header.gfx.animInfo.animID
	if m.actionState == 1 and animID ~= CHAR_ANIM_KIRBY_DODGE_LAND then
		set_mario_animation(m, CHAR_ANIM_KIRBY_DODGE_LAND)
	end

	m.actionTimer = m.actionTimer + 1
	if m.actionState < 1 and m.actionTimer < 20 then
		if m.intendedMag > 0 then intendedYaw = m.intendedYaw end

		m.vel.x = approach_s32(m.vel.x, m.forwardVel * sins(intendedYaw), 0x10, 0x10)
		m.vel.z = approach_s32(m.vel.z, m.forwardVel * coss(intendedYaw), 0x10, 0x10)
	end

	m.vel.x = clamp(m.vel.x, -64 / (m.actionState + 1), 64 / (m.actionState + 1))
	m.vel.z = clamp(m.vel.z, -64 / (m.actionState + 1), 64 / (m.actionState + 1))

	local stepCase = perform_air_step(m, 0)

	if stepCase == AIR_STEP_LANDED then
		play_mario_landing_sound(m, SOUND_ACTION_TERRAIN_LANDING)
		queue_rumble_data_mario(m, 3, 5)
		if m.actionState < 1 then
			m.vel.y = 16
			m.actionState = 1
			local velAbs = math.sqrt(m.vel.x^2 + m.vel.z^2)
			if velAbs > 10 then
				m.particleFlags = m.particleFlags | PARTICLE_SPARKLES
			end
		else
			m.forwardVel = 0
			set_mario_animation(m, MARIO_ANIM_CROUCHING)
			set_mario_action(m, ACT_START_CROUCHING, 0)
		end
		
	elseif stepCase == AIR_STEP_HIT_LAVA_WALL then
		lava_boost_on_wall(m)
	end

	return 0
end

hook_mario_action(ACT_KIRBY_DODGE, {every_frame = act_kirby_dodge, gravity = function (m)
	m.vel.y = m.vel.y - 5.5
	if m.vel.y < -75 then
		m.vel.y = -75
	end
end})

local allowedBehaviors = {
	{id = id_bhvBobomb,             canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvBreakableBoxSmall,  canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvBreakableBox,       canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, timer = 15}, 
	{id = id_bhvEnemyLakitu,        canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvFlyGuy,             canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvGoomba,             canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvHeaveHo,            canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvKoopa,              canRotate = true,  canEat = true,                                                     allowSuckFunc = function (o) return o.oKoopaMovementType < KOOPA_BP_KOOPA_THE_QUICK_BASE end,    deleteOnDetect = false}, 
	{id = id_bhvKoopaShell,         canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvMontyMoleRock,      canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	--{id = id_bhvMrBlizzard,         canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvMrBlizzardSnowball, canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvMrIParticle,        canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvScuttlebug,         canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvSkeeter,            canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvSmallBully,         canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, onEatFunc = function (o) 
		if o.parentObj and o.oBullySubtype == BULLY_STYPE_MINION then o.parentObj.oBullyKBTimerAndMinionKOCounter = o.parentObj.oBullyKBTimerAndMinionKOCounter + 1 end
	end, ability = KIRBY_COPY_STEEL}, 
	{id = id_bhvSmallChillBully,    canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, onEatFunc = function (o) 
		if o.parentObj and o.oBullySubtype == BULLY_STYPE_MINION then o.parentObj.oBullyKBTimerAndMinionKOCounter = o.parentObj.oBullyKBTimerAndMinionKOCounter + 1 end
	end},  
	{id = id_bhvSpindrift,          canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvSpiny,              canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvSwoop,              canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false},
	{id = id_bhvWaterBomb,          canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvWaterBombShadow,    canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = true }, 
	{id = id_bhvSmallPenguin,       canRotate = true,  canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvJumpingBox,         canRotate = true,  canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvWingCap,            canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvMetalCap,           canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvVanishCap,          canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvUkiki,              canRotate = true,  canEat = function (o) return o.oBehParams2ndByte == UKIKI_CAP end, allowSuckFunc = function (o) return o.oAction ~= UKIKI_ACT_GO_TO_CAGE end,                       deleteOnDetect = false}, 
	{id = id_bhvMips,               canRotate = true,  canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvSnufitBalls,        canRotate = false, canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvMoneybag,           canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, onEatFunc = function (o) 
		o.oNumLootCoins = 5
		obj_spawn_loot_yellow_coins(o, o.oNumLootCoins, 5)
	end},  
	{id = id_bhvMoneybagHidden,     canRotate = true,  canEat = true,                                                     allowSuckFunc = function (o) return o.oAction == FAKE_MONEYBAG_COIN_ACT_TRANSFORM end,           deleteOnDetect = true }, 
	{id = id_bhvToadMessage,        canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, onEatFunc = function (o, m)
		local dialogId = o.oToadMessageDialogId; local starInfo = {[gBehaviorValues.dialogs.ToadStar1Dialog] = 0, [gBehaviorValues.dialogs.ToadStar2Dialog] = 1, [gBehaviorValues.dialogs.ToadStar3Dialog] = 2}; if starInfo[dialogId] then bhv_spawn_star_no_level_exit(m.marioObj, starInfo[dialogId], 1) end
	end, isNPC = true, onLetGoFunc = function (o, m) local localFloor = find_floor_height(o.oPosX, o.oPosY, o.oPosZ); o.oPosY = localFloor end, onEatStart = function (o)
		local toadChar = gCharacters[CT_TOAD]; play_sound_with_freq_scale(toadChar.sounds[CHAR_SOUND_OOOF], o.header.gfx.cameraToObject, toadChar.soundFreqScale); o.oOpacity = 255; o.oToadMessageState = 1
	end}, 
	{id = id_bhv1Up,                canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true}, 
	{id = id_bhv1upRunningAway,     canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true}, 
	{id = id_bhv1upSliding,         canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true}, 
	{id = id_bhv1upWalking,         canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true}, 
	{id = id_bhv1upJumpOnApproach,  canRotate = false, canEat = false,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true}, 
	{id = id_bhvBobombBuddy,        canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true,
	onLetGoFunc = function (o, m) local localFloor = find_floor_height(o.oPosX, o.oPosY, o.oPosZ); o.oPosY = localFloor end}, 
	{id = id_bhvBobombBuddyOpensCannon,canRotate = true,canEat = true,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true, onEatFunc = function (o)
		local cannonClosed = cur_obj_nearest_object_with_behavior(get_behavior_from_id(id_bhvCannonClosed))
		if cannonClosed then cannonClosed.oAction = 2; save_file_set_cannon_unlocked() end
	end, onLetGoFunc = function (o, m)
		local localFloor = find_floor_height(o.oPosX, o.oPosY, o.oPosZ); o.oPosY = localFloor end
	}, 
	{id = id_bhvBoo,                canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, onEatFunc = function (o) o.oBooDeathStatus = 1 end, ability = KIRBY_COPY_GHOST},  
	{id = id_bhvGhostHuntBoo,       canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, onEatFunc = function (o)
		o.oBooDeathStatus = 1
		if o.oBooParentBigBoo then
			o.oBooParentBigBoo.oBigBooNumMinionBoosKilled = o.oBooParentBigBoo.oBigBooNumMinionBoosKilled + 1
			obj_mark_for_deletion(o) -- Done to make the puzzle jingle work.
			local dialogId = cur_obj_nearest_object_with_behavior(get_behavior_from_id(id_bhvGhostHuntBoo)) and DIALOG_107 or DIALOG_108
			if true then --if cur_obj_update_dialog(MARIO_DIALOG_LOOK_UP, DIALOG_FLAG_TEXT_DEFAULT, dialogId, 0) ~= 0 then -- TODO: need to wait until the newest update adds this function.
				if dialogId == DIALOG_108 then play_puzzle_jingle() end
			end
		end
	end, onEatStart = function (o)
		create_sound_spawner(SOUND_OBJ_DYING_ENEMY1)
	end, ability = KIRBY_COPY_GHOST},  
	{id = id_bhvMerryGoRoundBoo,    canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false, onEatFunc = function (o)
		o.oBooDeathStatus = 1
		if o.oBooParentBigBoo then o.oBooParentBigBoo.oBigBooNumMinionBoosKilled = o.oBooParentBigBoo.oBigBooNumMinionBoosKilled + 1 end
	end, ability = KIRBY_COPY_GHOST}, 
	{id = id_bhvCoinInsideBoo,      canRotate = false,  canEat = false,                                                   allowSuckFunc = function (o) return o.oAction > 0 end,                                           deleteOnDetect = false, isNPC = true}, 
	{id = id_bhvHauntedChair,       canRotate = true,   canEat = true,                                                    allowSuckFunc = function (o) return o.oAction > 0 and o.oHauntedChairUnkF4 == 0 end,             deleteOnDetect = false}, 
	{id = id_bhvFlyingBookend,      canRotate = true,   canEat = true,                                                    allowSuckFunc = function (o) return o.oAction > 0 end,                                           deleteOnDetect = false}, 
	{id = id_bhvHoot,               canRotate = true,   canEat = true,                                                    allowSuckFunc = function (o) return (o.header.gfx.node.flags & GRAPH_RENDER_INVISIBLE) == 0 end, deleteOnDetect = false, isNPC = true, ability = KIRBY_COPY_ANGEL}, 
	{id = id_bhvYoshi,              canRotate = true,   canEat = true,                                                    allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true, onEatFunc = function (o, m)
		play_sound(SOUND_GENERAL_COLLECT_1UP, gGlobalSoundSource); m.specialTripleJump = true; m.numLives = 100
	end, onEatStart = function (o)
		play_sound(SOUND_GENERAL_YOSHI_TALK, gGlobalSoundSource)
	end}, 
	{id = id_bhvStar,               canRotate = false, canEat = false,                                                    allowSuckFunc = function (o, m)
		local mO = m.marioObj
		local ray = collision_find_surface_on_ray(mO.oPosX, mO.oPosY + mO.hitboxHeight*0.5, mO.oPosZ, o.oPosX - mO.oPosX, (o.oPosY + o.hitboxHeight*0.5) - (mO.oPosY + mO.hitboxHeight*0.5), o.oPosZ - mO.oPosZ, 3)
		return ray.surface == nil
	end, deleteOnDetect = false}, 
	{id = id_bhvKirbyAbilityStar_JJJ, canRotate = false, canEat = true,                                                   allowSuckFunc = true,                                                                            deleteOnDetect = false, ability = -1}, 
	{id = id_bhvKirbyDropStar_JJJ,    canRotate = false, canEat = true,                                                   allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvButterfly,            canRotate = false, canEat = true,                                                   allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true, ability = KIRBY_COPY_GHOST}, 
	{id = id_bhvTripletButterfly,     canRotate = false, canEat = true,                                                   allowSuckFunc = true,                                                                            deleteOnDetect = false, isNPC = true, ability = KIRBY_COPY_GHOST}, 
	{id = id_bhvPokeyBodyPart,        canRotate = false, canEat = true, allowSuckFunc = function (o)
		return (o.oBehParams2ndByte + 1 == o.parentObj.oPokeyNumAliveBodyParts or o.oHasKirbySucked == 1) and o.oVelY == 0
	end, deleteOnDetect = false, 
	onEatStart = function (o)
		o.parentObj.oPokeyNumAliveBodyParts = o.parentObj.oPokeyNumAliveBodyParts - 1
		if o.oBehParams2ndByte == 0 then o.oNumLootCoins = -1 end o.oAction = 103
	end, 
	onEatFunc = function (o) if o.oBehParams2ndByte == 0 then o.parentObj.oPokeyHeadWasKilled = 1; o.oNumLootCoins = -1 end end, 
	onLetGoFunc = function (o) o.oAction = 100 end}, 
	{id = id_bhvHomingAmp,           canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
	{id = id_bhvCirclingAmp,         canRotate = true,  canEat = true,                                                     allowSuckFunc = true,                                                                            deleteOnDetect = false}, 
}

_G.kirbyDeluxe.hook_inhale_behavior = function (id, canRotate, canEat, allowSuckFunc, deleteOnDetect, onEatFunc, onEatStart, timer, isNPC, ability) -- Allows the modder to hook a custom behavior for Kirby to inhale.
	if not id then return end
	local trueCanRotate, trueCanEat, trueAllowSuckFunc, trueDeleteOnDetect, trueOnEatFunc, trueOnEatStart, trueIsNPC, trueAbility, trueTimer = true, true, true, false, nil, nil, false, nil, nil
	if canRotate ~= nil      then trueCanRotate = canRotate           end
	if canEat ~= nil         then trueCanEat = canEat                 end
	if allowSuckFunc ~= nil  then trueAllowSuckFunc = allowSuckFunc   end
	if deleteOnDetect ~= nil then trueDeleteOnDetect = deleteOnDetect end
	if onEatFunc ~= nil      then trueOnEatFunc = onEatFunc           end
	if isNPC ~= nil          then trueIsNPC = isNPC                   end
	if onEatStart ~= nil     then trueOnEatStart = onEatStart         end
	if ability ~= nil        then trueAbility = ability               end
	if timer ~= nil          then trueTimer = timer                   end
	return table.insert(allowedBehaviors, {
		id = id,                             -- Behavior ID of the object to inhale.
		canRotate = trueCanRotate,           -- Check to see if an object can rotate as its being inhaled.
		canEat = trueCanEat,                 -- Check to see if an object can be removed once it reaches Kirby's mouth.
		allowSuckFunc = trueAllowSuckFunc,   -- Special checks for special objects (I.E. Koopa the Quick)
		deleteOnDetect = trueDeleteOnDetect, -- Deletes an object if it's within Kirby's inhale range.
		onEatFunc = trueOnEatFunc,           -- Special function that activates once the object's been deleted (I.E. add to Big Bully #2's condition once a bully has been eaten)
		onEatStart = trueOnEatStart,         -- Special function that activates the moment the object starts getting inhaled, good for single-frame sounds.
		timer = trueTimer,                   -- How long should the object "shake" before getting inhaled? (Set to -1 for infinite shaking, also controls size of Star Bullet depending on the timer's multiple of 15)
		isNPC = trueIsNPC,                   -- Adds to "Unusual Objects" check.
		ability = trueAbility                -- Add Copy Ability to enemy.
	})
end

_G.kirbyDeluxe.edit_inhale_behavior = function (id, canRotate, canEat, allowSuckFunc, deleteOnDetect, onEatFunc, onEatStart, timer, isNPC, ability) -- Allows the modder to edit an existing behavior for Kirby to inhale.
	if not id then return end
	local returnBeh
	for i = 1, #allowedBehaviors do
		if allowedBehaviors[i].id == id then
			returnBeh = allowedBehaviors[i]
			break
		end
	end
	if returnBeh then
		if canRotate ~= nil      then returnBeh.canRotate = canRotate           end
		if canEat ~= nil         then returnBeh.canEat = canEat                 end
		if allowSuckFunc ~= nil  then returnBeh.allowSuckFunc = allowSuckFunc   end
		if deleteOnDetect ~= nil then returnBeh.deleteOnDetect = deleteOnDetect end
		if onEatFunc ~= nil      then returnBeh.onEatFunc = onEatFunc           end
		if onEatStart ~= nil     then returnBeh.onEatStart = onEatStart         end
		if timer ~= nil          then returnBeh.timer = timer                   end
		if isNPC ~= nil          then returnBeh.isNPC = isNPC                   end
		if ability ~= nil        then returnBeh.ability = ability               end
	end
end

-- Keeping original definitions for legacy reasons.
_G.kirbyInhaleHookBehavior = _G.kirbyDeluxe.hook_inhale_behavior
_G.kirbyInhaleEditBehavior = _G.kirbyDeluxe.edit_inhale_behavior

if not betterCoins then -- Prevents coins messing up with Squishy's "Better Coins".
	_G.kirbyInhaleHookBehavior(id_bhvBlueCoinJumping,     false, false, true,                                   false, nil, nil, nil, true)
	_G.kirbyInhaleHookBehavior(id_bhvYellowCoin,          false, false, true,                                   false, nil, nil, nil, true)
	_G.kirbyInhaleHookBehavior(id_bhvMovingYellowCoin,    false, false, true,                                   false, nil, nil, nil, true)
	_G.kirbyInhaleHookBehavior(id_bhvTemporaryYellowCoin, false, false, true,                                   false, nil, nil, nil, true)
	_G.kirbyInhaleHookBehavior(id_bhvRedCoin,             false, false, true,                                   false, nil, nil, nil, true)
	_G.kirbyInhaleHookBehavior(id_bhvBlueCoinSliding,     false, false, true,                                   false, nil, nil, nil, true)
	_G.kirbyInhaleHookBehavior(id_bhvHiddenBlueCoin,      false, false, function (o) return o.oAction == 2 end, false, nil, nil, nil, true)
end

function run_func_or_get_var(x, ...) if type(x) == "function" then return x(...) else return x end end
local ENEMY_SPEED = 72.5
local PLAYER_ANGLE_LIMIT = 35
local TURN_SPEED = 0x750
local SUCK_SPEED = 0x800
local TURN_ANGLE_SPEED = 10
local PLAYER_LAUNCH_RADIUS = 100
local ACCEPTABLE_DIST = 700
local ACCEPTABLE_VERT_DIST = 150
local EAT_DIST = 215
local PLAYER_INHALE_MULT = 0.75

local sPrevStickInput = false -- I worry that this might not work exactly in actual multiplayer, should I put this in a gPlayerSyncTable entry?
function act_being_inhaled(m)
	local BUTTON_PRESS_LIMIT = 8
	local BUTTON_PRESS_TIME = 30

	if m.actionState == 0 then
		play_character_sound(m, CHAR_SOUND_WHOA)
	end
	m.actionState = 1

	local mOther = gMarioStates[network_local_index_from_global(m.marioObj.oKirbySuckPlayer)] -- Original player that started the inhale.
	local o = m.marioObj
	
	local waterCond = (mOther.waterLevel and mOther.pos.y < (mOther.waterLevel - 30)) or (mOther.action == ACT_CROUCHING or mOther.action == ACT_CROUCH_SLIDE)
	or ((mOther.action & ACT_GROUP_MASK) == ACT_GROUP_CUTSCENE and not (mOther.action == ACT_PULLING_DOOR or mOther.action == ACT_PUSHING_DOOR)) or (mOther.action & ACT_FLAG_INTANGIBLE) ~= 0 or (mOther.action & ACT_FLAG_INVULNERABLE) ~= 0
	or (mOther.marioObj.header.gfx.node.flags & GRAPH_RENDER_ACTIVE) == 0
	local escapeCond = m.actionArg >= BUTTON_PRESS_LIMIT
	
	--local waterCond = mOther.waterLevel and mOther.pos.y < (mOther.waterLevel - 30)
	if mOther.action == ACT_JUMP_KICK or waterCond or escapeCond then
		o.oPosX = mOther.pos.x + sins(mOther.faceAngle.y) * PLAYER_LAUNCH_RADIUS
		o.oPosY = mOther.pos.y + 25
		o.oPosZ = mOther.pos.z + coss(mOther.faceAngle.y) * PLAYER_LAUNCH_RADIUS
		obj_update_gfx_pos_and_angle(o)
		m.pos.x, m.pos.y, m.pos.z = o.oPosX, o.oPosY, o.oPosZ
	
		m.faceAngle.x = mOther.faceAngle.x
		m.faceAngle.y = mOther.faceAngle.y
		m.faceAngle.z = mOther.faceAngle.z
		
		m.marioObj.header.gfx.node.flags = m.marioObj.header.gfx.node.flags | GRAPH_RENDER_ACTIVE
		set_mario_action(m, ACT_GRABBED, 0)
		m.marioObj.oInteractStatus = m.marioObj.oInteractStatus | (INT_STATUS_MARIO_UNK2 + INT_STATUS_MARIO_UNK6)
		local floorObjectVel = (mOther.floor and mOther.floor.object and mOther.floor.object.oForwardVel) or 0
		m.forwardVel = mOther.forwardVel + floorObjectVel + 64
        m.vel.y = 10
		
		if waterCond or escapeCond then
			if escapeCond and not waterCond then
				m.vel.y = 24; set_mario_action(mOther, ACT_JUMP_KICK, 0)
			end
			gPlayerSyncTable[mOther.playerIndex].kirbyMouthCounter_JJJ = 0
			play_character_sound(mOther, CHAR_SOUND_PUNCH_HOO)
			play_character_sound(m, CHAR_SOUND_OOOF)
		end
		return
	end
	
	local angle = mario_obj_angle_to_object(mOther, m.marioObj)
	local angleDiff = (sm64_to_degrees(mOther.faceAngle.y) - sm64_to_degrees(angle) + 180 + 360) % 360 - 180
	
	--local distToKirby = calc_abs_dist({x = m.pos.x, y = m.pos.y, z = m.pos.z}, {x = mOther.pos.x, y = mOther.pos.y, z = mOther.pos.z})
	local distToKirby = dist_between_objects(m.marioObj, mOther.marioObj)
	
	set_mario_animation(m, CHAR_ANIM_BACKWARD_AIR_KB)
	if (m.marioObj.header.gfx.node.flags & GRAPH_RENDER_ACTIVE) ~= 0 then
		if mOther.action ~= ACT_KIRBY_INHALE or not (angleDiff <= PLAYER_ANGLE_LIMIT and angleDiff >= -PLAYER_ANGLE_LIMIT) or mOther.action == ACT_BEING_INHALED then
			return set_mario_action(m, ACT_FREEFALL, 0)
		end
		
		local turnAngle = get_area_update_counter() * 840 * TURN_ANGLE_SPEED
		obj_set_move_angle(o, approach_s32(o.oMoveAnglePitch, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.oMoveAngleYaw, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.oMoveAngleRoll, turnAngle, TURN_SPEED, TURN_SPEED))
		obj_set_gfx_angle(o, approach_s32(o.header.gfx.angle.x, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.header.gfx.angle.y, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.header.gfx.angle.z, turnAngle, TURN_SPEED, TURN_SPEED))
		obj_set_face_angle(o, approach_s32(o.oFaceAnglePitch, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.oFaceAngleYaw, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.oFaceAngleRoll, turnAngle, TURN_SPEED, TURN_SPEED))
	
		o.oPosX = approach_f32(o.oPosX, o.oPosX - (sins(angle) * ENEMY_SPEED), SUCK_SPEED, SUCK_SPEED)
		o.oPosY = approach_f32(o.oPosY, mOther.pos.y, ENEMY_SPEED / 4, ENEMY_SPEED / 4)
		o.oPosZ = approach_f32(o.oPosZ, o.oPosZ - (coss(angle) * ENEMY_SPEED), SUCK_SPEED, SUCK_SPEED)
		if distToKirby < EAT_DIST then
			m.marioObj.header.gfx.node.flags = m.marioObj.header.gfx.node.flags & ~GRAPH_RENDER_ACTIVE
			queue_rumble_data_mario(m, 3, 80)

			mOther.vel.y, mOther.forwardVel = 7, 0
			play_kirby_sound(KIRBY_SOUND_OBJECT, mOther.pos, 1)
			
			gPlayerSyncTable[mOther.playerIndex].kirbyMouthCounter_JJJ = -1
		end
	else
		o.oPosX, o.oPosY, o.oPosZ = mOther.pos.x, mOther.pos.y, mOther.pos.z

		m.actionTimer = math.max(m.actionTimer - 1, 0)
		if m.actionTimer <= 0 then m.actionArg = 0 end

		local stickFlippedCond = sPrevStickInput ~= (m.input & INPUT_ZERO_MOVEMENT)
		local buttonPressCond = (m.input & (INPUT_A_PRESSED | INPUT_B_PRESSED | INPUT_Z_PRESSED)) ~= 0 or stickFlippedCond or gPlayerSyncTable[mOther.playerIndex].kirbyMouthCounter_JJJ == 0
		if buttonPressCond then
			if m.actionTimer <= 0 then play_character_sound(m, CHAR_SOUND_UH); m.actionTimer = BUTTON_PRESS_TIME end
			m.actionArg = m.actionArg + 1
		end
		sPrevStickInput = m.input & INPUT_ZERO_MOVEMENT
	end
	obj_update_gfx_pos_and_angle(o)
	m.pos.x, m.pos.y, m.pos.z = o.oPosX, o.oPosY, o.oPosZ
end

hook_mario_action(ACT_BEING_INHALED, act_being_inhaled)

hook_event(HOOK_MARIO_UPDATE, function (m)
	local idx = m.playerIndex
	
	local currChar = charSelect.character_get_current_number(0)
	local isInhaling = idx == 0 and m.action == ACT_KIRBY_INHALE
	
	if gServerSettings.playerInteractions == PLAYER_INTERACTIONS_PVP then
		for i = 0, (MAX_PLAYERS - 1) do
			if i ~= m.playerIndex and m.action ~= ACT_KIRBY_INHALE and m.action ~= ACT_BEING_INHALED then
				local mOther = gMarioStates[i]
				
				if is_player_active(mOther) ~= 0 then
					local angle = mario_obj_angle_to_object(mOther, m.marioObj)
					local angleDiff = (sm64_to_degrees(mOther.faceAngle.y) - sm64_to_degrees(angle) + 180 + 360) % 360 - 180
					--local distToKirby = calc_abs_dist({x = m.pos.x, y = m.pos.y, z = m.pos.z}, {x = mOther.pos.x, y = mOther.pos.y, z = mOther.pos.z})
					local distToKirby = dist_between_objects(m.marioObj, mOther.marioObj)
					local distCheck = distToKirby < ACCEPTABLE_DIST * PLAYER_INHALE_MULT and math.abs(mOther.pos.y - m.pos.y) < ACCEPTABLE_VERT_DIST * PLAYER_INHALE_MULT and (angleDiff <= PLAYER_ANGLE_LIMIT and angleDiff >= -PLAYER_ANGLE_LIMIT) and mOther.action == ACT_KIRBY_INHALE
					
					if distCheck and ((m.action & ACT_FLAG_INVULNERABLE) == 0 and (m.action & ACT_FLAG_INTANGIBLE) == 0) then
						m.marioObj.oKirbySuckPlayer = network_global_index_from_local(mOther.playerIndex)
						set_mario_action(m, ACT_BEING_INHALED, 0)
					end
				end
			end
		end
	end

	-- Stuff for Dedede's super jump.
	if gServerSettings.playerInteractions == PLAYER_INTERACTIONS_PVP or gServerSettings.playerInteractions == PLAYER_INTERACTIONS_SOLID then
		for i = 0, (MAX_PLAYERS - 1) do
			if i ~= m.playerIndex and ((m.action & ACT_FLAG_INVULNERABLE) == 0 and (m.action & ACT_FLAG_INTANGIBLE) == 0) then
				local mOther = gMarioStates[i]
				if is_player_active(mOther) ~= 0 and dist_between_objects(m.marioObj, mOther.marioObj) < 375 then
					if mOther.action == ACT_DEDEDE_JUMP_LAND and mOther.actionTimer <= 1 then
						set_camera_shake_from_hit(SHAKE_ENV_BOWSER_JUMP)
						set_mario_action(m, ACT_SHOCKWAVE_BOUNCE, 0)
					end
				end
			end
		end
	end
	
	-- For pre-inhale shaking.
	local SHAKE_MULT = 1000
	local shakeVars = {-SHAKE_MULT, SHAKE_MULT, SHAKE_MULT, -SHAKE_MULT}

	for i = 1, #allowedBehaviors do
		local currentBehavior = allowedBehaviors[i]
		local o = obj_get_first_with_behavior_id(currentBehavior.id)
		while o do
			local angle = mario_obj_angle_to_object(m, o)
			local angleDiff = (sm64_to_degrees(m.faceAngle.y) - sm64_to_degrees(angle) + 180 + 360) % 360 - 180
			--local distToKirby = calc_abs_dist({x = o.oPosX, y = o.oPosY, z = o.oPosZ}, {x = m.pos.x, y = m.pos.y, z = m.pos.z})
			local distToKirby = dist_between_objects(o, m.marioObj)
			local distCheck = distToKirby < ACCEPTABLE_DIST and math.abs(m.pos.y - o.oPosY) < ACCEPTABLE_VERT_DIST and (angleDiff <= PLAYER_ANGLE_LIMIT and angleDiff >= -PLAYER_ANGLE_LIMIT) and isInhaling

			if (o.oKirbySuckPlayer == 0 or idx + 1 == o.oKirbySuckPlayer) and run_func_or_get_var(currentBehavior.allowSuckFunc, o, m) and (not currentBehavior.isNPC or gGlobalSyncTable.kirbyUnusualObjects) then
				if distCheck then
					if o.oHasKirbySucked == 0 then
						network_init_object(o, false, nil)
						if currentBehavior.onEatStart and type(currentBehavior.onEatStart) ~= "boolean" then
							currentBehavior.onEatStart(o, m)
						end
					end
					if currentBehavior.deleteOnDetect then obj_mark_for_deletion(o); break end

					local canRotate = run_func_or_get_var(currentBehavior.canRotate, o)
					local canEat = run_func_or_get_var(currentBehavior.canEat, o)
							
					o.oHasKirbySucked = 1
					o.oKirbySuckPlayer = network_global_index_from_local(idx) + 1

					if not currentBehavior.timer or (type(currentBehavior.timer) ~= "boolean" and o.oKirbySuckTimer >= currentBehavior.timer) then
						if canRotate then
							local turnAngle = get_area_update_counter() * 840 * TURN_ANGLE_SPEED
							obj_set_move_angle(o, approach_s32(o.oMoveAnglePitch, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.oMoveAngleYaw, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.oMoveAngleRoll, turnAngle, TURN_SPEED, TURN_SPEED))
							obj_set_gfx_angle(o, approach_s32(o.header.gfx.angle.x, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.header.gfx.angle.y, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.header.gfx.angle.z, turnAngle, TURN_SPEED, TURN_SPEED))
							obj_set_face_angle(o, approach_s32(o.oFaceAnglePitch, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.oFaceAngleYaw, turnAngle, TURN_SPEED, TURN_SPEED), approach_s32(o.oFaceAngleRoll, turnAngle, TURN_SPEED, TURN_SPEED))
						end
						
						o.oPosX = approach_f32(o.oPosX, o.oPosX - (sins(angle) * ENEMY_SPEED), SUCK_SPEED, SUCK_SPEED)
						o.oPosY = approach_f32(o.oPosY, m.pos.y, ENEMY_SPEED / 4, ENEMY_SPEED / 4)
						o.oPosZ = approach_f32(o.oPosZ, o.oPosZ - (coss(angle) * ENEMY_SPEED), SUCK_SPEED, SUCK_SPEED)
						
						obj_update_gfx_pos_and_angle(o)
						
						if distToKirby < EAT_DIST then
							if currentBehavior.onEatFunc then currentBehavior.onEatFunc(o, m) end
							if canEat then
								local coinAmount = math.max(o.oNumLootCoins or 0, o.oDamageOrCoinValue or 0)
								if o.oNumLootCoins < 0 then
									o.oNumLootCoins = math.max(o.oNumLootCoins, 1)
									obj_spawn_loot_blue_coins(o, 1, 1, 0)
								else
									if obj_has_behavior_id(o, id_bhvKoopaShell) == 0 then
										if obj_has_behavior_id(o, id_bhvBobomb) ~= 0 then
											o.oNumLootCoins = 1
										elseif obj_has_behavior_id(o, id_bhvBreakableBoxSmall) ~= 0 then
											o.oNumLootCoins = 3
										end
										obj_spawn_loot_yellow_coins(o, o.oNumLootCoins, 5)
									end
								end

								queue_rumble_data_mario(m, 3, 80)
								o.activeFlags = ACTIVE_FLAG_DEACTIVATED
								o.oInteractStatus = 0
								
								m.vel.y, m.forwardVel = 7, 0
								play_kirby_sound(KIRBY_SOUND_OBJECT, m.pos, 1)
								if gPlayerSyncTable[idx].kirbyMouthCounter_JJJ >= 0 then
									if currentBehavior.ability and currChar == kirbyCharID then
										-- "math.random" added to replicate the "Mix" roulette, too lazy to implement the actual roulette itself.
										gPlayerSyncTable[idx].kirbyToAbility = 
											(gPlayerSyncTable[idx].kirbyToAbility ~= 0 and gPlayerSyncTable[idx].kirbyToAbility ~= currentBehavior.ability) and math.random(1, #kirbyAbilityHooks)
											or (currentBehavior.ability ~= -1 and currentBehavior.ability or o.oBehParams)
									end
									gPlayerSyncTable[idx].kirbyMouthCounter_JJJ = gPlayerSyncTable[idx].kirbyMouthCounter_JJJ + 1 + (math.floor(o.oKirbySuckTimer / 15))
								end
							else
								obj_set_move_angle(o, 0, 0, 0)
								obj_set_gfx_angle(o, 0, 0, 0)
								obj_set_face_angle(o, 0, 0, 0)
								o.oHasKirbySucked = 0
								o.oKirbySuckPlayer = 0
								goto continue
							end
						end
					elseif currentBehavior.timer and type(currentBehavior.timer) ~= "boolean" and (o.oKirbySuckTimer < currentBehavior.timer or currentBehavior.timer < 0) then
						if canRotate then
							local modulus = (o.oKirbySuckTimer % 4) + 1
							obj_set_face_angle(o, 0, o.oFaceAngleYaw + shakeVars[modulus], 0)
						end
						if currentBehavior.timer >= 0 then o.oKirbySuckTimer = o.oKirbySuckTimer + 1 end
					end
				elseif o.oHasKirbySucked == 1 then -- Reset enemy.
					if currentBehavior.onLetGoFunc then currentBehavior.onLetGoFunc(o, m) end
					obj_set_move_angle(o, 0, 0, 0)
					obj_set_gfx_angle(o, 0, 0, 0)
					obj_set_face_angle(o, 0, 0, 0)
					o.oHasKirbySucked = 0
					o.oKirbySuckPlayer = 0
					o.oKirbySuckTimer = 0
					goto continue
				end
			end
			
			if o.oHasKirbySucked == 1 then
				network_send_object(o, true)
			end
			
			::continue::
			o = obj_get_next_with_same_behavior_id(o)
		end
	end
end)

local SUCK_TIMER = 75
function act_kirby_inhale(m)
	local startPos = {x = 0, y = 0, z = 0}
	
	mario_drop_held_object(m)
	
	if m.actionTimer == 0 and m.playerIndex == 0 then
		local currChar = charSelect.character_get_current_number(m.playerIndex)
		play_kirby_sound(currChar == dededeCharID and DEDEDE_SOUND_INHALE or KIRBY_SOUND_INHALE, m.pos, 1)
		--queue_rumble_data_mario(m, SUCK_TIMER, 30) -- a0 -> time, b0 -> pulse?
	end

	queue_rumble_data_mario(m, 1, 1)
	
	m.actionTimer = m.actionTimer + 1
	local kirbyIsTired = m.actionTimer > SUCK_TIMER
	
	local steepFloorCond = m.pos.y == m.floorHeight and (mario_floor_is_steep(m) == 1 or should_begin_sliding(m) == 1)
	local letGoButtonCond = (m.controller.buttonDown & B_BUTTON) == 0 or kirbyIsTired
	
	if mario_check_object_grab(m) ~= 0 then
		set_mario_animation(m, CHAR_ANIM_FIRST_PUNCH)
		m.marioObj.header.gfx.animInfo.animFrame = 4
        return 1
    end
	
	if letGoButtonCond then
		if kirbyIsTired then play_kirby_sound(KIRBY_SOUND_LAND, m.pos, 1) end
		if m.pos.y == m.floorHeight then
			return set_mario_action(m, ACT_IDLE, 0)
		else
			return set_mario_action(m, ACT_FREEFALL, 0)
		end
	end

	if steepFloorCond then
		return set_mario_action(m, ACT_BEGIN_SLIDING, 0)
	end

	m.actionState = 0

	vec3f_copy(startPos, m.pos)
	
	m.forwardVel = approach_s32(m.forwardVel, math.min(m.forwardVel, 25), 0.5, 16)
	if m.intendedMag == 0 or m.pos.y ~= m.floorHeight then
		set_mario_animation(m, CHAR_ANIM_KIRBY_INHALE_IDLE)
	else
		set_mario_anim_with_accel(m, CHAR_ANIM_KIRBY_INHALE_MOVE, m.intendedMag * 2000)
		play_step_sound(m, 13, 26)
	end

	update_air_with_turn(m)
	perform_air_step(m, 0)
	
	return 0
end

hook_mario_action(ACT_KIRBY_INHALE, {every_frame = act_kirby_inhale, gravity = function (m)
	m.vel.y = m.vel.y - 4
	if m.vel.y < -75 then
		m.vel.y = -75
	end
end})