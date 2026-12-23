-- name: [CS] \\#FF79AA\\Kirby \\#FFFF3C\\Deluxe!
-- description: Play as the pink puffball warrior with a moveset inspired by \\#FFFF3C\\Kirby and the Forgotten Land (2022)\\#DBDBDB\\, comes with both "Normal" and "Classic" costumes!\n\nKirby is owned by HAL Laboratory, Inc., voice clips from existing works (K64, SSB, SSBM) by Makiko Ohmoto.\n\n\\#ff7777\\This Pack requires Character Select\nto use as a Library!
-- category: characters

if incompatibilityCond then return 0 end

-- Load Animations
local animFiles = get_mod_files(get_active_mod(), "anims")
for _, name in pairs(animFiles) do
	require(string.gsub(name, ".lua", ""))
end

-- Kirby/General Sound Effects
KIRBY_SOUND_COPY =        audio_sample_load("SOUND_COPY.ogg")
KIRBY_SOUND_OBJECT =      audio_sample_load("SOUND_OBJECT.ogg")
KIRBY_SOUND_LAND =        audio_sample_load("SOUND_LAND.ogg")
KIRBY_SOUND_STEP =        audio_sample_load("SOUND_STEP.ogg")
KIRBY_SOUND_HIT =         audio_sample_load("SOUND_HITENEMY.ogg")
KIRBY_SOUND_BOSS_HIT =    audio_sample_load("SOUND_HITBOSS.ogg")
KIRBY_SOUND_BOSS_DEFEAT = audio_sample_load("SOUND_DEFEATBOSS.ogg")
KIRBY_SOUND_INHALE =      audio_sample_load("SOUND_INHALE.ogg")
KIRBY_SOUND_SLIDE =       audio_sample_load("SOUND_SLIDE_KICK.ogg")
KIRBY_SOUND_HURT =        audio_sample_load("SOUND_HURT.ogg")
KIRBY_SOUND_1UP =         audio_sample_load("SOUND_1UP.ogg")
KIRBY_SOUND_REMOVE =      audio_sample_load("SOUND_REMOVE.ogg")
KIRBY_SOUND_DOOR =        audio_sample_load("SOUND_DOOR.ogg")

DEDEDE_SOUND_INHALE = audio_sample_load("SOUND_INHALE_DDD.ogg")

-- KIRBY --
E_MODEL_KIRBY = smlua_model_util_get_id("kirby_geo")

local TEX_GRAFFITI_KIRBY = get_texture_info("KirbyDX_KirbyGraffiti")
local TEX_KIRBY_LIFE_ICON = get_texture_info("KirbyDX_Icon") 

CHAR_SOUND_BOWSER_SWING = CHAR_SOUND_MAX + 1
local VOICE_KIRBY_HERE_WE_GO =   audio_sample_load('VOICE_LETSAGO2.ogg')
local VOICE_KIRBY_BOWSER =       audio_sample_load('VOICE_BOWSER.ogg')
local VOICE_KIRBY_BOWSER_THROW = audio_sample_load('VOICE_BOWSER_THROW.ogg')
local VOICE_KIRBY_YAHOO =        audio_sample_load('VOICE_LETSAGO3.ogg')

local function check_bowser_throw(m, origReturn)
	if m.playerIndex == 0 and m.action == ACT_HOLDING_BOWSER and gNetworkPlayers[0].currLevelNum == LEVEL_BOWSER_3 then
		local nearestBowser = cur_obj_nearest_object_with_behavior(get_behavior_from_id(id_bhvBowser))
		if nearestBowser.oHealth == 1 then
			local nearestBomb = cur_obj_nearest_object_with_behavior(get_behavior_from_id(id_bhvBowserBomb)) -- Originally from Bowser QTE by Squishy6094
			local bombAngle = atan2s(nearestBomb.oPosZ - m.pos.z, nearestBomb.oPosX - m.pos.x)
			if m.angleVel.y >= 0xFFF and math.abs(math.s16(m.faceAngle.y - bombAngle)) < 0x1200 then
				return VOICE_KIRBY_BOWSER_THROW
			end
		end
	end
	return origReturn
end

KIRBY_VOICETABLE = {
	[CHAR_SOUND_PUNCH_YAH] =          'SOUND_LAUNCH_STAR.ogg', 
	[CHAR_SOUND_PUNCH_WAH] =          'SOUND_SWALLOW.ogg', 
	[CHAR_SOUND_PUNCH_HOO] =          'SOUND_EXHALE.ogg', 
	[CHAR_SOUND_YAH_WAH_HOO] =        'SOUND_JUMP.ogg', 
	[CHAR_SOUND_HOOHOO] =             'SOUND_PUFF.ogg', 
	[CHAR_SOUND_YAHOO] =              'SOUND_JUMP.ogg', 

	[CHAR_SOUND_OKEY_DOKEY] =         'VOICE_LETSAGO2.ogg', 
	[CHAR_SOUND_HELLO] =              {'VOICE_LETSAGO4.ogg', 'VOICE_LETSAGO.ogg', 'VOICE_LETSAGO3.ogg', 'VOICE_LETSAGO2.ogg'}, 
	[CHAR_SOUND_LETS_A_GO] =          'VOICE_LETSAGO2.ogg', 
	[CHAR_SOUND_YAHOO_WAHA_YIPPEE] =  function (m) return is_moveset_off() and VOICE_KIRBY_YAHOO or nil end, 
	[CHAR_SOUND_UH] =                 'VOICE_LEDGE.ogg', 
	[CHAR_SOUND_UH2] =                'VOICE_ATTACK.ogg', 
	[CHAR_SOUND_OOOF] =               'VOICE_HURT2.ogg', 
	[CHAR_SOUND_OOOF2] =              'VOICE_HURT.ogg', 
	[CHAR_SOUND_HAHA] =               'VOICE_ATTACK.ogg', 
	[CHAR_SOUND_HAHA_2] =             'VOICE_ATTACK.ogg', 
	[CHAR_SOUND_DOH] =                'VOICE_HURT.ogg', 
	[CHAR_SOUND_WHOA] =               'VOICE_WHOA.ogg', 
	[CHAR_SOUND_EEUH] =               'VOICE_LIFT.ogg', 
	[CHAR_SOUND_WAAAOOOW] =           'VOICE_FALL.ogg', 
	[CHAR_SOUND_TWIRL_BOUNCE] =       'VOICE_ATTACK.ogg', 
	[CHAR_SOUND_GROUND_POUND_WAH] =   'VOICE_ATTACK.ogg', 
	[CHAR_SOUND_WAH2] =               'VOICE_BIG_THROW.ogg', 
	[CHAR_SOUND_HRMM] =               'VOICE_LIFT.ogg', 
	[CHAR_SOUND_HERE_WE_GO] =         function (m) return check_bowser_throw(m, m.action == ACT_HOLDING_BOWSER and VOICE_KIRBY_BOWSER or VOICE_KIRBY_HERE_WE_GO) end, 
	[CHAR_SOUND_SO_LONGA_BOWSER] =    function (m) return check_bowser_throw(m, VOICE_KIRBY_BOWSER) end, 
	[CHAR_SOUND_ATTACKED] =     {'VOICE_HURT.ogg', 'VOICE_HURT3.ogg', 'VOICE_HURT2.ogg'}, 
	[CHAR_SOUND_PANTING] =      'VOICE_PANT.ogg', 
	[CHAR_SOUND_ON_FIRE] =      'VOICE_BURNING.ogg', 
	[CHAR_SOUND_DYING] =    'VOICE_DYING.ogg', 
	[CHAR_SOUND_DROWNING] = 'VOICE_HURT2.ogg', 
	[CHAR_SOUND_MAMA_MIA] = 'VOICE_DYING2.ogg', 
	[CHAR_SOUND_BOWSER_SWING] = 'VOICE_BOWSER_SWING.ogg', 

	--[SOUND_MENU_THANK_YOU_PLAYING_MY_GAME] = 'SOUND_KIRBYS_BIRTHDAY.ogg', 
}

local VOICE_DEDEDE_HERE_WE_GO = audio_sample_load('VOICEDDD_HEREWEGO.ogg')
local VOICE_DEDEDE_BOWSER =     audio_sample_load('VOICEDDD_BOWSER1.ogg')

local DEDEDE_VOICETABLE = {
	[CHAR_SOUND_PUNCH_YAH] =          'SOUND_LAUNCH_STAR.ogg', 
	[CHAR_SOUND_PUNCH_WAH] =          'SOUND_SWALLOW.ogg', 
	[CHAR_SOUND_PUNCH_HOO] =          'SOUND_EXHALE.ogg', 
	[CHAR_SOUND_YAH_WAH_HOO] =        'SOUND_JUMP_DDD.ogg', 
	[CHAR_SOUND_HOOHOO] =             'SOUND_PUFF_DDD.ogg', 
	[CHAR_SOUND_YAHOO] =              'SOUND_JUMP_DDD.ogg', 

	[CHAR_SOUND_WAAAOOOW] =           'VOICEDDD_FALL.ogg', 
	[CHAR_SOUND_SO_LONGA_BOWSER] =    {'VOICEDDD_BOWSER1.ogg', 'VOICEDDD_BOWSER2.ogg'}, 
	[CHAR_SOUND_DYING] =              'VOICEDDD_DYING.ogg',
	[CHAR_SOUND_DOH] =                'VOICEDDD_HURT2.ogg', 
	[CHAR_SOUND_OOOF2] =              'VOICEDDD_HURT3.ogg', 
	[CHAR_SOUND_OOOF2] =              'VOICEDDD_HURT.ogg', 
	[CHAR_SOUND_ATTACKED] =           'VOICEDDD_HURT.ogg', 
	[CHAR_SOUND_WHOA] =               'VOICEDDD_WHOA.ogg', 
	[CHAR_SOUND_UH] =                 'VOICEDDD_HURT3.ogg', 
	[CHAR_SOUND_UH2] =                'VOICEDDD_BIG_THROW.ogg', 
	[CHAR_SOUND_WAH2] =               'VOICEDDD_BIG_THROW.ogg', 
	[CHAR_SOUND_OKEY_DOKEY] =         'VOICEDDD_LETSAGO.ogg', 
	[CHAR_SOUND_LETS_A_GO] =          'VOICEDDD_OKEYDOKEY.ogg', 
	[CHAR_SOUND_HERE_WE_GO] =         function (m) return m.action == ACT_HOLDING_BOWSER and VOICE_DEDEDE_BOWSER or VOICE_DEDEDE_HERE_WE_GO end, 
	[CHAR_SOUND_MAMA_MIA] =           'VOICEDDD_MAMAMIA.ogg', 
	[CHAR_SOUND_DROWNING] =           'VOICEDDD_HURT2.ogg', 
	[CHAR_SOUND_ON_FIRE] =            'VOICEDDD_BIG_THROW.ogg', 
	[CHAR_SOUND_PANTING] =            'VOICEDDD_PANT.ogg', 
	[CHAR_SOUND_HAHA] =               'VOICEDDD_HEREWEGO.ogg', 
	[CHAR_SOUND_HAHA_2] =             'VOICEDDD_LETSAGO.ogg', 
	[CHAR_SOUND_EEUH] =               'VOICEDDD_LIFT.ogg', 
	[CHAR_SOUND_HRMM] =               'VOICEDDD_LIFT.ogg', 
	[CHAR_SOUND_GROUND_POUND_WAH] =   'VOICEDDD_HURT2.ogg', 
	[CHAR_SOUND_TWIRL_BOUNCE] =       'VOICEDDD_BIG_THROW.ogg', 
	[CHAR_SOUND_YAHOO_WAHA_YIPPEE] =  'VOICEDDD_YAHOO.ogg', 

	--[SOUND_MENU_THANK_YOU_PLAYING_MY_GAME] = 'SOUND_KIRBYS_BIRTHDAY.ogg', 
}

KIRBY_PALETTES = {
	{
		name = "Kirby Pink",
		[PANTS] = "FF79AA", [SHIRT] = "FF79AA", [GLOVES] = "FF79AA", [HAIR] = "FF79AA", [SKIN] = "FF79AA", [CAP] = "FF79AA",
		[SHOES] = "FF0032", [EMBLEM] = "FFFF00"
	}, {
		name = "Keeby Yellow",
		[PANTS] = "FFC800", [SHIRT] = "FFC800", [GLOVES] = "FFC800", [HAIR] = "FFC800", [SKIN] = "FFC800", [CAP] = "FFC800",
		[SHOES] = "E16100", [EMBLEM] = "FFFF00"
	}, {
		name = "Red",
		[PANTS] = "E4003E", [SHIRT] = "E4003E", [GLOVES] = "E4003E", [HAIR] = "E4003E", [SKIN] = "E4003E", [CAP] = "E4003E",
		[SHOES] = "7F0040", [EMBLEM] = "FFFF00"
	}, {
		name = "Blue",
		[PANTS]  = "46E1FF", [SHIRT] = "46E1FF", [GLOVES] = "46E1FF", [HAIR] = "46E1FF", [SKIN] = "46E1FF", [CAP] = "46E1FF",
		[SHOES] = "004BFF", [EMBLEM] = "FFFF00"
	}, {
		name = "Green",
		[PANTS] = "4CE046", [SHIRT] = "4CE046", [GLOVES] = "4CE046", [HAIR] = "4CE046", [SKIN] = "4CE046", [CAP] = "4CE046",
		[SHOES] = "246842", [EMBLEM] = "FFFF00"
	}, {
		name = "Orange",
		[PANTS] = "F88400", [SHIRT] = "F88400", [GLOVES] = "F88400", [HAIR] = "F88400", [SKIN] = "F88400", [CAP] = "F88400",
		[SHOES] = "F84800", [EMBLEM] = "FFFF00"
	}, {
		name = "Snow",
		[PANTS] = "D8FFFF", [SHIRT] = "D8FFFF", [GLOVES] = "D8FFFF", [HAIR] = "D8FFFF", [SKIN] = "D8FFFF", [CAP] = "D8FFFF",
		[SHOES] = "F8371F", [EMBLEM] = "FFFF00"
	}, {
		name = "Carbon",
		[PANTS] = "444C4C", [SHIRT] = "444C4C", [GLOVES] = "444C4C", [HAIR] = "444C4C", [SKIN] = "444C4C", [CAP] = "444C4C",
		[SHOES] = "F86900", [EMBLEM] = "FFFF00"
	}, {
		name = "Sapphire",
		[PANTS] = "7488F8", [SHIRT] = "7488F8", [GLOVES] = "7488F8", [HAIR] = "7488F8", [SKIN] = "7488F8", [CAP] = "7488F8",
		[SHOES] = "4908CC", [EMBLEM] = "FFFF00"
	}, {
		name = "Grape",
		[PANTS] = "B674C8", [SHIRT] = "B674C8", [GLOVES] = "B674C8", [HAIR] = "B674C8", [SKIN] = "B674C8", [CAP] = "B674C8",
		[SHOES] = "A72090", [EMBLEM] = "FFFF00"
	}, {
		name = "Emerald",
		[PANTS] = "6DF89F", [SHIRT] = "6DF89F", [GLOVES] = "6DF89F", [HAIR] = "6DF89F", [SKIN] = "6DF89F", [CAP] = "6DF89F",
		[SHOES] = "F88C00", [EMBLEM] = "FFFF00"
	}, {
		name = "Chocolate",
		[PANTS] = "C65C35", [SHIRT] = "C65C35", [GLOVES] = "C65C35", [HAIR] = "C65C35", [SKIN] = "C65C35", [CAP] = "C65C35",
		[SHOES] = "991015", [EMBLEM] = "FFFF00"
	}, {
		name = "Cherry",
		[PANTS] = "FF56A5", [SHIRT] = "FF56A5", [GLOVES] = "FF56A5", [HAIR] = "FF56A5", [SKIN] = "FF56A5", [CAP] = "FF56A5",
		[SHOES] = "18B64A", [EMBLEM] = "FFFF00"
	}, {
		name = "Chalk",
		[PANTS] = "CDCDCD", [SHIRT] = "CDCDCD", [GLOVES] = "CDCDCD", [HAIR] = "CDCDCD", [SKIN] = "CDCDCD", [CAP] = "CDCDCD",
		[SHOES] = "727272", [EMBLEM] = "FFFF00"
	}, {
		name = "Mirror Shadow",
		[PANTS] = "6D6D7C", [SHIRT] = "6D6D7C", [GLOVES] = "6D6D7C", [HAIR] = "6D6D7C", [SKIN] = "6D6D7C", [CAP] = "6D6D7C",
		[SHOES] = "2A2A3D", [EMBLEM] = "FFFF00"
	}, {
		name = "Ivory",
		[PANTS] = "EAC28A", [SHIRT] = "EAC28A", [GLOVES] = "EAC28A", [HAIR] = "EAC28A", [SKIN] = "EAC28A", [CAP] = "EAC28A",
		[SHOES] = "A15C11", [EMBLEM] = "FFFF00"
	}, {
		name = "Lime",
		[PANTS] = "64FF00", [SHIRT] = "64FF00", [GLOVES] = "64FF00", [HAIR] = "64FF00", [SKIN] = "64FF00", [CAP] = "64FF00",
		[SHOES] = "DB7918", [EMBLEM] = "FFFF00"
	}, {
		name = "White",
		[PANTS] = "E5E5E5", [SHIRT] = "E5E5E5", [GLOVES] = "E5E5E5", [HAIR] = "E5E5E5", [SKIN] = "E5E5E5", [CAP] = "E5E5E5",
		[SHOES] = "B2B2B2", [EMBLEM] = "FFFF00"
	}, {
		name = "Lavender",
		[PANTS] = "C786E7", [SHIRT] = "C786E7", [GLOVES] = "C786E7", [HAIR] = "C786E7", [SKIN] = "C786E7", [CAP] = "C786E7",
		[SHOES] = "715CC2", [EMBLEM] = "FFFF00"
	}, {
		name = "GB Memories",
		[PANTS] = "C0B89B", [SHIRT] = "C0B89B", [GLOVES] = "C0B89B", [HAIR] = "C0B89B", [SKIN] = "C0B89B", [CAP] = "C0B89B",
		[SHOES] = "6B6350", [EMBLEM] = "FFFF00"
	},
}

local TEX_PIE = {
	[1] = get_texture_info("KirbyDX_Pie1"),
	[2] = get_texture_info("KirbyDX_Pie2"),
	[3] = get_texture_info("KirbyDX_Pie3"),
	[4] = get_texture_info("KirbyDX_Pie4"),
	[5] = get_texture_info("KirbyDX_Pie5"),
	[6] = get_texture_info("KirbyDX_Pie6"),
	[7] = get_texture_info("KirbyDX_Pie7"),
	[8] = get_texture_info("KirbyDX_Pie8"),
}

local KIRBY_HEALTHMETER = {
    label = {
        left = get_texture_info("KirbyDX_LeftHealth"),
        right = get_texture_info("KirbyDX_RightHealth"),
    },
    pie = TEX_PIE
}

E_MODEL_ABILITY_STAR = smlua_model_util_get_id("ability_star_geo")
kirbyCaps = {
	normal = smlua_model_util_get_id("kirby_cap_geo"),
	wing = smlua_model_util_get_id("kirby_cap_wing_geo"),
	metal = smlua_model_util_get_id("kirby_cap_metal_geo"),
	metalWing = smlua_model_util_get_id("kirby_cap_metal_wing_geo")
}

for i = 1, #KIRBY_PALETTES do
	charSelect.character_add_palette_preset(E_MODEL_KIRBY, KIRBY_PALETTES[i], KIRBY_PALETTES[i].name)
end

kirbyCharID = charSelect.character_add("Kirby", "The fearless hero of Planet Popstar! His naïveté may lead him to act on sheer impulse, but this pink puffball will do whatever it takes to protect their friends from evil, hopefully he'll get a slice of cake afterward as a reward!", "@funkymonkeyjay", "FF79AA", E_MODEL_KIRBY, CT_MARIO, TEX_KIRBY_LIFE_ICON)
charSelect.character_add_health_meter(kirbyCharID, KIRBY_HEALTHMETER)

--kirbyRetroCosID = charSelect.character_add_costume(kirbyCharID, "Kirby (Classic)", "The one that started it all! Coming in like a warm spring breeze in the early 90s, this helper-turned-hero's got the agility and bravery to take on the nefarious King De-... Bowser?! ... Ah, forget it, you know what they say, can't go wrong with taking on the classics every once in a while!", "@funkymonkeyjay", "FF79AA", E_MODEL_KIRBY_RETRO, CT_MARIO, TEX_KIRBY_LIFE_ICON)
kirbyRetroCosID = charSelect.character_add_costume(kirbyCharID, "Kirby (Classic)", "The one that started it all! Coming in like a warm spring breeze in the early 90s, this helper-turned-hero's got the agility and bravery to take on the nefarious King De-... Bowser?! ... Ah, forget it, you know what they say, can't go wrong with taking on the classics every once in a while!", "@funkymonkeyjay", "FF79AA", E_MODEL_KIRBY, CT_MARIO, TEX_KIRBY_LIFE_ICON)
charSelect.character_add_costume_health_meter(kirbyCharID, kirbyRetroCosID, KIRBY_HEALTHMETER)

charSelect.character_add_caps(E_MODEL_KIRBY, kirbyCaps)
charSelect.character_add_voice(E_MODEL_KIRBY, KIRBY_VOICETABLE)
charSelect.character_add_animations(E_MODEL_KIRBY, kirbyAnims.anims, kirbyAnims.eyes)

--charSelect.character_add_caps(E_MODEL_KIRBY_RETRO, kirbyCaps)
--charSelect.character_add_voice(E_MODEL_KIRBY_RETRO, KIRBY_VOICETABLE)

local KIRBY_MENU_THEME = audio_stream_load("menu.ogg")
charSelect.character_add_menu_instrumental(kirbyCharID, KIRBY_MENU_THEME)
charSelect.character_add_graffiti(kirbyCharID, TEX_GRAFFITI_KIRBY)

charSelect.character_set_category(kirbyCharID, "Kirby", true)

-- KING DEDEDE --
E_MODEL_DEDEDE =     smlua_model_util_get_id("dedede_geo")
E_MODEL_DEDEDE_K64 = smlua_model_util_get_id("dedede_k64_geo")

local TEX_GRAFFITI_DEDEDE = get_texture_info("KirbyDX_DededeGraffiti")
local TEX_DEDEDE_LIFE_ICON = get_texture_info("KirbyDX_IconDDD") 

local DEDEDE_PALETTES = {
	{
		name = "Your Majesty",
		[PANTS] = "FFDA89", [SHIRT] = "FF0000", [GLOVES] = "FFBC00", [HAIR] = "FFCF00", 
		[SKIN] = "0089FF", [CAP] = "FF0000", [SHOES] = "FFCF00", [EMBLEM] = "FFBC00"
	},
	{
		name = "Mirror Shadow",
		[PANTS] = "000000", [SHIRT] = "6D0D10", [GLOVES] = "585858", [HAIR] = "585858", 
		[SKIN] = "000000", [CAP] = "6D0D10", [SHOES] = "585858", [EMBLEM] = "585858"
	},
	{
		name = "Parallel",
		[PANTS] = "FFB6B2", [SHIRT] = "373737", [GLOVES] = "A727AD", [HAIR] = "A727AD", 
		[SKIN] = "666666", [CAP] = "373737", [SHOES] = "A727AD", [EMBLEM] = "8D2298"
	},
	{
		name = "GB Memories",
		[PANTS] = "9B9576", [SHIRT] = "BEAD96", [GLOVES] = "BEAD96", [HAIR] = "C0B89B", 
		[SKIN] = "6B6350", [CAP] = "88826B", [SHOES] = "D1CBBA", [EMBLEM] = "95916E"
	},
}

for i = 1, #DEDEDE_PALETTES do
	charSelect.character_add_palette_preset(E_MODEL_DEDEDE,     DEDEDE_PALETTES[i], DEDEDE_PALETTES[i].name)
	charSelect.character_add_palette_preset(E_MODEL_DEDEDE_K64, DEDEDE_PALETTES[i], DEDEDE_PALETTES[i].name)
end

local DEDEDE_HEALTHMETER = {
    label = {
        left = get_texture_info("KirbyDX_LeftHealthDDD"),
        right = get_texture_info("KirbyDX_RightHealthDDD"),
    },
    pie = TEX_PIE
}

local dededeCaps = {
	normal = smlua_model_util_get_id("dedede_cap_geo"),
	wing = smlua_model_util_get_id("dedede_cap_wing_geo"),
	metal = smlua_model_util_get_id("dedede_cap_metal_geo"),
	metalWing = smlua_model_util_get_id("dedede_cap_metal_geo")
}

dededeCharID = charSelect.character_add("King Dedede", "The self-proclaimed king of Dream Land! He may be a bit of an egocentric troublemaker with a gluttonous appetite, but really, his heart of gold can shine whenever the situation calls for it, such as protecting the Dream Land residents, especially his Waddle Dee servants from time-to-time. Therefore; one could make the argument that a slice of cake for ol' Triple-D may be well-earned!", "@funkymonkeyjay", "0089FF", E_MODEL_DEDEDE, CT_MARIO, TEX_DEDEDE_LIFE_ICON, 1.6)
charSelect.character_add_health_meter(dededeCharID, DEDEDE_HEALTHMETER)
charSelect.character_set_nickname(dededeCharID, "Dedede")

dededeK64CosID = charSelect.character_add_costume(dededeCharID, "Dedede (Kirby 64)", "The reluctant hero is here! After getting possessed for the 2nd time, the king takes initiative and leads the effort to stop the Dark Matter from taking ov- ... Huh? That's not how the story goes? Oh well.", "@funkymonkeyjay", "0089FF", E_MODEL_DEDEDE_K64, CT_MARIO, TEX_DEDEDE_LIFE_ICON, 1.6)
charSelect.character_add_costume_health_meter(dededeCharID, dededeK64CosID, DEDEDE_HEALTHMETER)

charSelect.character_add_caps(E_MODEL_DEDEDE, dededeCaps)
charSelect.character_add_voice(E_MODEL_DEDEDE, DEDEDE_VOICETABLE)
charSelect.character_add_animations(E_MODEL_DEDEDE, dededeAnims.anims, dededeAnims.eyes, dededeAnims.hands)

charSelect.character_add_caps(E_MODEL_DEDEDE_K64, dededeCaps)
charSelect.character_add_voice(E_MODEL_DEDEDE_K64, DEDEDE_VOICETABLE)
charSelect.character_add_animations(E_MODEL_DEDEDE_K64, dededeAnims.anims, dededeAnims.eyes, dededeAnims.hands)

charSelect.character_add_menu_instrumental(dededeCharID, KIRBY_MENU_THEME)
charSelect.character_add_graffiti(dededeCharID, TEX_GRAFFITI_DEDEDE)
charSelect.character_set_category(dededeCharID, "Kirby", true)

-- SEQUENCES
SEQ_KIRBY_TRIUMPH = smlua_audio_utils_allocate_sequence()
smlua_audio_utils_replace_sequence(SEQ_KIRBY_TRIUMPH, 0x1A, 100, "mus_triumph_return")
charSelect.character_add_sequence_replacement(kirbyCharID, SEQ_EVENT_CUTSCENE_VICTORY, SEQ_KIRBY_TRIUMPH)
charSelect.character_add_sequence_replacement(dededeCharID, SEQ_EVENT_CUTSCENE_VICTORY, SEQ_KIRBY_TRIUMPH)

SEQ_KIRBY_DEATH = smlua_audio_utils_allocate_sequence()
smlua_audio_utils_replace_sequence(SEQ_KIRBY_DEATH, 0x14, 75, "mus_death")

SEQ_KIRBY_POWER = smlua_audio_utils_allocate_sequence()
smlua_audio_utils_replace_sequence(SEQ_KIRBY_POWER, 0x11, 100, "mus_power")
charSelect.character_add_sequence_replacement(kirbyCharID, SEQ_EVENT_POWERUP, SEQ_KIRBY_POWER)
charSelect.character_add_sequence_replacement(kirbyCharID, SEQ_EVENT_METAL_CAP, SEQ_KIRBY_POWER)
charSelect.character_add_sequence_replacement(dededeCharID, SEQ_EVENT_POWERUP, SEQ_KIRBY_POWER)

SEQ_KIRBY_MASKED = smlua_audio_utils_allocate_sequence()
smlua_audio_utils_replace_sequence(SEQ_KIRBY_MASKED, 0x2A, 100, "mus_masked")
charSelect.character_add_sequence_replacement(dededeCharID, SEQ_EVENT_METAL_CAP, SEQ_KIRBY_MASKED)

SEQ_KIRBY_CREDITS = smlua_audio_utils_allocate_sequence()
smlua_audio_utils_replace_sequence(SEQ_KIRBY_CREDITS, 0x2A, 100, "mus_credits")
charSelect.character_add_sequence_replacement(kirbyCharID, SEQ_EVENT_CUTSCENE_CREDITS, SEQ_KIRBY_CREDITS)
charSelect.character_add_sequence_replacement(dededeCharID, SEQ_EVENT_CUTSCENE_CREDITS, SEQ_KIRBY_CREDITS)

SEQ_KIRBY_DANCE = smlua_audio_utils_allocate_sequence()
smlua_audio_utils_replace_sequence(SEQ_KIRBY_DANCE, 0x2A, 100, "mus_dance")

-- OBJECT/TEXTURE REPLACEMENTS
local TEX_BUTTERFLY = get_texture_info("KirbyDX_ButterflyTex")
charSelect.character_add_texture_replacement(kirbyCharID, "butterfly_seg3_texture_030043A8", TEX_BUTTERFLY)
charSelect.character_add_texture_replacement(dededeCharID, "butterfly_seg3_texture_030043A8", TEX_BUTTERFLY)

local E_MODEL_STAR_BLOCK = smlua_model_util_get_id("star_block_geo")
charSelect.character_add_model_replacement(kirbyCharID, id_bhvBreakableBox, E_MODEL_STAR_BLOCK)
charSelect.character_add_model_replacement(kirbyCharID, id_bhvBreakableBoxSmall, E_MODEL_STAR_BLOCK)
charSelect.character_add_model_replacement(dededeCharID, id_bhvBreakableBox, E_MODEL_STAR_BLOCK)
charSelect.character_add_model_replacement(dededeCharID, id_bhvBreakableBoxSmall, E_MODEL_STAR_BLOCK)

local TEX_KIRBY_ONE_UP = get_texture_info("KirbyDX_1upTex")
local TEX_DEDEDE_ONE_UP = get_texture_info("KirbyDX_1upTexDDD")
charSelect.character_add_texture_replacement(kirbyCharID, "mushroom_1up_seg3_texture_03029628", TEX_KIRBY_ONE_UP)
charSelect.character_add_texture_replacement(dededeCharID, "mushroom_1up_seg3_texture_03029628", TEX_DEDEDE_ONE_UP)

local TEX_KIRBY_TRANSITION = get_texture_info("KirbyDX_Transition")
charSelect.character_add_texture_replacement(kirbyCharID, "texture_transition_mario", TEX_KIRBY_TRANSITION)
charSelect.character_add_texture_replacement(dededeCharID, "texture_transition_mario", TEX_KIRBY_TRANSITION)

-- CONFIG
gGlobalSyncTable.kirbyUnusualObjects = false
gGlobalSyncTable.kirbyCanAirRide = true

OPTION_UNUSUAL_OBJS = charSelect.add_option("Inhale Unusuals", nil, nil, nil, {"Allows Kirby/Dedede", "To Inhale Unusual Objects", "(Host Only)"}, false)
OPTION_AIR_RIDE =     charSelect.add_option("Allow Air Ride", nil, nil, nil, {"Allows Air Ride Mechanic", "on Koopa Shells for Kirby/Dedede", "(Host Only)"}, false)
charSelect.get_option(OPTION_UNUSUAL_OBJS).lock = function () if not network_is_server() then return "Host Only" end end
charSelect.get_option(OPTION_AIR_RIDE).lock =     function () if not network_is_server() then return "Host Only" end end

if network_is_server() then -- Loads a host's config.
	-- Loading config.
	local configNameUnusual = "kirbyDeluxeUnusualCond_JJJ"
	if mod_storage_exists(configNameUnusual) then gGlobalSyncTable.kirbyUnusualObjects = mod_storage_load_bool(configNameUnusual) end
	mod_storage_save_bool(configNameUnusual, gGlobalSyncTable.kirbyUnusualObjects)

	local configNameAirRide = "kirbyDeluxeAirRide_JJJ"
	if mod_storage_exists(configNameAirRide) then gGlobalSyncTable.kirbyCanAirRide = mod_storage_load_bool(configNameAirRide) end
	mod_storage_save_bool(configNameAirRide, gGlobalSyncTable.kirbyCanAirRide)

	-- Setting config on start.
	charSelect.set_options_status(OPTION_UNUSUAL_OBJS, gGlobalSyncTable.kirbyUnusualObjects and 1 or 0)
	charSelect.set_options_status(OPTION_AIR_RIDE,     gGlobalSyncTable.kirbyCanAirRide     and 1 or 0)

	-- Updating config.
	local prevCondUnusual = gGlobalSyncTable.kirbyUnusualObjects
	local prevCondAirRide = gGlobalSyncTable.kirbyCanAirRide
    hook_event(HOOK_UPDATE, function()
		gGlobalSyncTable.kirbyUnusualObjects = charSelect.get_options_status(OPTION_UNUSUAL_OBJS) ~= 0
		if gGlobalSyncTable.kirbyUnusualObjects ~= prevCondUnusual then mod_storage_save_bool(configNameUnusual, gGlobalSyncTable.kirbyUnusualObjects) end
		prevCondUnusual = gGlobalSyncTable.kirbyUnusualObjects

		gGlobalSyncTable.kirbyCanAirRide = charSelect.get_options_status(OPTION_AIR_RIDE) ~= 0
		if gGlobalSyncTable.kirbyCanAirRide ~= prevCondAirRide then mod_storage_save_bool(configNameAirRide, gGlobalSyncTable.kirbyCanAirRide) end
		prevCondAirRide = gGlobalSyncTable.kirbyCanAirRide
	end)
end

-- CREDITS
local MOD_NAME = "Kirby Deluxe!"
charSelect.credit_add(MOD_NAME, "Nintendo/HAL Labs.", "Kirby (Franchise)")
charSelect.credit_add(MOD_NAME, "Squishy6094", "Copy Ability System\n\"Star Updraft\" Obj.\nGordo Object\nIdeas + Assistance")
for i = 1, 3 do charSelect.credit_add(MOD_NAME, "", "") end
charSelect.credit_add(MOD_NAME, "pancakesSM64", "\"KDL Credits\" M64\n\"Masked Dedede\" M64\n\"Kirby Dance\" M64")
for i = 1, 2 do charSelect.credit_add(MOD_NAME, "", "") end
charSelect.credit_add(MOD_NAME, "WindowBreaker", "\"Jay Boy\" Render")
charSelect.credit_add(MOD_NAME, "EmilyEmmi", "Footstep Sound Help")
charSelect.credit_add(MOD_NAME, "Cooliokid 956", "Inhale Vortex Help")
charSelect.credit_add(MOD_NAME, "Morishiko", "Some Dedede Palettes")
charSelect.credit_add(MOD_NAME, "Wikirby", "Kirby Series Assets")

-- SO RETRO! COMPATIBILITY
if retroCharAPI then
	-- Kirby Colors
	local NES_OUTLINE = {r = 0, g = 0, b = 0}
	local NES_SHADE = {r = 252, g = 110, b = 202}
	local NES_MAIN = {r = 251, g = 193, b = 227}
	local NES_SHADE_FIRE = {r = 251, g = 129, b = 116}
	local NES_MAIN_FIRE = {r = 251, g = 201, b = 195}

	-- Dedede Colors
	local NES_DEDEDE_SHADE = {r = 180, g = 50, b = 36}
	local NES_DEDEDE_MAIN = {r = 255, g = 255, b = 255}
	local NES_DEDEDE_SHADE_FIRE = {r = 84, g = 30, b = 4}
	local NES_DEDEDE_MAIN_FIRE = {r = 180, g = 30, b = 36}

	function setup_retro_sprites()
		retroCharAPI.add_cs_character_sprites(kirbyCharID, get_texture_info("KirbyDX_SmallKirby"), get_texture_info("KirbyDX_BigKirby"), 16, 16, 3, 24, 24, 2)
		retroCharAPI.add_cs_character_palette(kirbyCharID, {NES_OUTLINE, NES_SHADE, NES_MAIN}, {NES_OUTLINE, NES_SHADE_FIRE, NES_MAIN_FIRE}, 1, 3)

		retroCharAPI.add_cs_character_sprites(dededeCharID, get_texture_info("KirbyDX_SmallDedede"), get_texture_info("KirbyDX_BigDedede"), 24, 24, 3, 32, 32, 3)
		retroCharAPI.add_cs_character_palette(dededeCharID, {NES_OUTLINE, NES_DEDEDE_SHADE, NES_DEDEDE_MAIN}, {NES_OUTLINE, NES_DEDEDE_SHADE_FIRE, NES_DEDEDE_MAIN_FIRE}, 1, 3)
	end
	hook_event(HOOK_ON_MODS_LOADED, setup_retro_sprites)
end

-- SIMPLE API HOOK
_G.kirbyDeluxe = {}
_G.kirbyDeluxe.add_anim_to_mouth = function (index, func_or_index) kirbyAnims.mouth[index] = func_or_index end
--kirbyDeluxe.addAnimToMouth(CHAR_ANIM_A_POSE, 4)

-- DOOR TRANSITION SOUND
hook_event(HOOK_ON_SCREEN_TRANSITION, function (type)
	local currChar = charSelect.character_get_current_number()
	if not (currChar == kirbyCharID or currChar == dededeCharID) then return end
	if type == WARP_TRANSITION_FADE_INTO_CIRCLE and (gMarioStates[0].action & ACT_FLAG_AIR) == 0 then
		play_kirby_sound(KIRBY_SOUND_DOOR, gGlobalSoundSource, 2)
	end
end)

-- MISC. FUNCTIONS
function get_player_count()
	local count = 0
	local mObj = obj_get_first(OBJ_LIST_PLAYER)
    while mObj do
		local m = get_mario_state_from_object(mObj)
		if is_player_in_local_area(m) ~= 0 then
			count = count + 1
		end
		mObj = obj_get_next(mObj)
	end
	return count
end

function is_moveset_off() -- Global function to check if movesets are off or restricted.
	return charSelect.are_movesets_restricted() or charSelect.get_options_status(charSelect.optionTableRef.localMoveset) == 0
	--return charSelect.get_options_status(charSelect.optionTableRef.localMoveset) == 0
end

function play_kirby_sound(modAudio, pos, vol)
	if is_game_paused() or charSelect.is_menu_open() then return end
	return audio_sample_play(modAudio, pos, vol or 1)
end