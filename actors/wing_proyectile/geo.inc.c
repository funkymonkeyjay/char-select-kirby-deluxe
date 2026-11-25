const GeoLayout wing_proyectile_geo[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_NODE_START(),
		GEO_OPEN_NODE(),
			GEO_DISPLAY_LIST(LAYER_ALPHA, wing_proyectile_Feather_Proyectile_DL__mesh_layer_4),
		GEO_CLOSE_NODE(),
		GEO_DISPLAY_LIST(LAYER_ALPHA, wing_proyectile_material_revert_render_settings),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
