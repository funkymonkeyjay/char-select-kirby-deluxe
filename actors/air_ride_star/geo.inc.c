const GeoLayout air_ride_star_geo[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, air_ride_star_Air_Ride_Machine_DL_mesh_layer_1),
		GEO_DISPLAY_LIST(LAYER_TRANSPARENT, air_ride_star_Air_Ride_Machine_DL_mesh_layer_5),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
