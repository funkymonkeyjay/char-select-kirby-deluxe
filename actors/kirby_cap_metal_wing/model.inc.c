Texture kirby_cap_metal_wing_Star_Rim_ia8[] = {
	#include "actors/kirby_cap_metal_wing/Star_Rim.ia8.inc.c"
};

Texture kirby_cap_metal_wing_Ability_Star_ci8[] = {
	#include "actors/kirby_cap_metal_wing/Ability_Star.ci8.inc.c"
};

Texture kirby_cap_metal_wing_Ability_Star_pal_rgba16[] = {
	#include "actors/kirby_cap_metal_wing/Ability_Star.rgba16.pal"
};

Vtx kirby_cap_metal_wing_Rim_DL_mesh_layer_5_vtx_0[3] = {
	{{{0, 165, 0}, 0, {496, -1027}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{110, -55, 0}, 0, {1515, 1011}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-110, -55, 0}, 0, {-523, 1011}, {0x00, 0x00, 0x81, 0xFF}}},
};

Gfx kirby_cap_metal_wing_Rim_DL_mesh_layer_5_tri_0[] = {
	gsSPVertex(kirby_cap_metal_wing_Rim_DL_mesh_layer_5_vtx_0 + 0, 3, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSPEndDisplayList(),
};

Vtx kirby_cap_metal_wing_Star_DL_mesh_layer_1_vtx_0[10] = {
	{{{0, 0, 18}, 0, {-1092, -580}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, 44, 0}, 0, {-1092, -580}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-17, 17, 0}, 0, {-1092, -580}, {0xA7, 0x5B, 0x00, 0xFF}}},
	{{{17, 17, 0}, 0, {-1092, -580}, {0x59, 0x5B, 0x00, 0xFF}}},
	{{{44, 0, 0}, 0, {-1092, -580}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{17, -17, 0}, 0, {-1092, -580}, {0x58, 0xA4, 0x00, 0xFF}}},
	{{{0, -43, 0}, 0, {-1092, -580}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-17, -16, 0}, 0, {-1092, -580}, {0xA9, 0xA4, 0x00, 0xFF}}},
	{{{-45, 0, 0}, 0, {-1092, -580}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 0, -18}, 0, {-1092, -580}, {0x00, 0x00, 0x81, 0xFF}}},
};

Gfx kirby_cap_metal_wing_Star_DL_mesh_layer_1_tri_0[] = {
	gsSPVertex(kirby_cap_metal_wing_Star_DL_mesh_layer_1_vtx_0 + 0, 10, 0),
	gsSP2Triangles(0, 1, 2, 0, 0, 3, 1, 0),
	gsSP2Triangles(0, 4, 3, 0, 0, 5, 4, 0),
	gsSP2Triangles(0, 6, 5, 0, 0, 7, 6, 0),
	gsSP2Triangles(0, 8, 7, 0, 0, 2, 8, 0),
	gsSP2Triangles(2, 9, 8, 0, 2, 1, 9, 0),
	gsSP2Triangles(3, 9, 1, 0, 3, 4, 9, 0),
	gsSP2Triangles(5, 9, 4, 0, 5, 6, 9, 0),
	gsSP2Triangles(7, 9, 6, 0, 7, 8, 9, 0),
	gsSPEndDisplayList(),
};


Gfx mat_kirby_cap_metal_wing_Star_Rim[] = {
	gsSPClearGeometryMode(G_CULL_BACK),
	gsDPPipeSync(),
	gsDPSetCombineLERP(0, 0, 0, TEXEL0, 0, 0, 0, TEXEL0, 0, 0, 0, TEXEL0, 0, 0, 0, TEXEL0),
	gsDPSetAlphaDither(G_AD_NOISE),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPSetTextureImage(G_IM_FMT_IA, G_IM_SIZ_8b_LOAD_BLOCK, 1, kirby_cap_metal_wing_Star_Rim_ia8),
	gsDPSetTile(G_IM_FMT_IA, G_IM_SIZ_8b_LOAD_BLOCK, 0, 0, 7, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0),
	gsDPLoadBlock(7, 0, 0, 511, 512),
	gsDPSetTile(G_IM_FMT_IA, G_IM_SIZ_8b, 4, 0, 0, 0, G_TX_CLAMP | G_TX_NOMIRROR, 5, 0, G_TX_CLAMP | G_TX_NOMIRROR, 5, 0),
	gsDPSetTileSize(0, 0, 0, 124, 124),
	gsSPEndDisplayList(),
};

Gfx mat_revert_kirby_cap_metal_wing_Star_Rim[] = {
	gsSPSetGeometryMode(G_CULL_BACK),
	gsDPPipeSync(),
	gsDPSetAlphaDither(G_AD_DISABLE),
	gsSPEndDisplayList(),
};

Gfx mat_kirby_cap_metal_wing_Star__Metal_Wing_[] = {
	gsSPSetGeometryMode(G_TEXTURE_GEN),
	gsDPPipeSync(),
	gsDPSetCombineLERP(0, 0, 0, TEXEL0, 0, 0, 0, ENVIRONMENT, 0, 0, 0, TEXEL0, 0, 0, 0, ENVIRONMENT),
	gsDPSetAlphaDither(G_AD_NOISE),
	gsDPSetTextureLUT(G_TT_RGBA16),
	gsSPTexture(960, 960, 0, 0, 1),
	gsDPSetTextureImage(G_IM_FMT_RGBA, G_IM_SIZ_16b, 1, kirby_cap_metal_wing_Ability_Star_pal_rgba16),
	gsDPSetTile(0, 0, 0, 256, 5, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0),
	gsDPLoadTLUTCmd(5, 21),
	gsDPSetTextureImage(G_IM_FMT_CI, G_IM_SIZ_8b_LOAD_BLOCK, 1, kirby_cap_metal_wing_Ability_Star_ci8),
	gsDPSetTile(G_IM_FMT_CI, G_IM_SIZ_8b_LOAD_BLOCK, 0, 0, 7, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0),
	gsDPLoadBlock(7, 0, 0, 127, 1024),
	gsDPSetTile(G_IM_FMT_CI, G_IM_SIZ_8b, 2, 0, 0, 0, G_TX_WRAP | G_TX_NOMIRROR, 4, 0, G_TX_WRAP | G_TX_NOMIRROR, 4, 0),
	gsDPSetTileSize(0, 0, 0, 60, 60),
	gsSPEndDisplayList(),
};

Gfx mat_revert_kirby_cap_metal_wing_Star__Metal_Wing_[] = {
	gsSPClearGeometryMode(G_TEXTURE_GEN),
	gsDPPipeSync(),
	gsDPSetAlphaDither(G_AD_DISABLE),
	gsDPSetTextureLUT(G_TT_NONE),
	gsSPEndDisplayList(),
};

Gfx kirby_cap_metal_wing_Rim_DL_mesh_layer_5[] = {
	gsSPDisplayList(mat_kirby_cap_metal_wing_Star_Rim),
	gsSPDisplayList(kirby_cap_metal_wing_Rim_DL_mesh_layer_5_tri_0),
	gsSPDisplayList(mat_revert_kirby_cap_metal_wing_Star_Rim),
	gsSPEndDisplayList(),
};

Gfx kirby_cap_metal_wing_Star_DL_mesh_layer_1[] = {
	gsSPDisplayList(mat_kirby_cap_metal_wing_Star__Metal_Wing_),
	gsSPDisplayList(kirby_cap_metal_wing_Star_DL_mesh_layer_1_tri_0),
	gsSPDisplayList(mat_revert_kirby_cap_metal_wing_Star__Metal_Wing_),
	gsSPEndDisplayList(),
};

Gfx kirby_cap_metal_wing_material_revert_render_settings[] = {
	gsDPPipeSync(),
	gsSPSetGeometryMode(G_LIGHTING),
	gsSPClearGeometryMode(G_TEXTURE_GEN),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsDPSetAlphaCompare(G_AC_NONE),
	gsDPSetTextureImage(G_IM_FMT_RGBA, G_IM_SIZ_16b_LOAD_BLOCK, 1, 0),
	gsDPSetTile(G_IM_FMT_RGBA, G_IM_SIZ_16b_LOAD_BLOCK, 0, 0, 7, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0, G_TX_WRAP  | G_TX_NOMIRROR, 0, 0),
	gsDPLoadBlock(7, 0, 0, 1023, 256),
	gsDPSetTile(G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 0, 0, 0, G_TX_CLAMP | G_TX_NOMIRROR, 5, 0, G_TX_CLAMP | G_TX_NOMIRROR, 5, 0),
	gsDPSetTileSize(0, 0, 0, 124, 124),
	gsDPSetTextureImage(G_IM_FMT_RGBA, G_IM_SIZ_16b_LOAD_BLOCK, 1, 0),
	gsDPSetTile(G_IM_FMT_RGBA, G_IM_SIZ_16b_LOAD_BLOCK, 0, 256, 6, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0, G_TX_WRAP | G_TX_NOMIRROR, 0, 0),
	gsDPLoadBlock(6, 0, 0, 1023, 256),
	gsDPSetTile(G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 256, 1, 0, G_TX_CLAMP | G_TX_NOMIRROR, 5, 0, G_TX_CLAMP | G_TX_NOMIRROR, 5, 0),
	gsDPSetTileSize(1, 0, 0, 124, 124),
	gsSPEndDisplayList(),
};

