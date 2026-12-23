const GeoLayout dedede_spark_Spark_Switch_opt1[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_ALPHA, dedede_spark_Spark_DL_mesh_layer_4_mat_override_Spark_2_0),
	GEO_CLOSE_NODE(),
	GEO_RETURN(),
};
const GeoLayout dedede_spark_Spark_Switch_opt2[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_ALPHA, dedede_spark_Spark_DL_mesh_layer_4_mat_override_Spark_3_1),
	GEO_CLOSE_NODE(),
	GEO_RETURN(),
};
const GeoLayout dedede_spark_Spark_Switch_opt3[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_ALPHA, dedede_spark_Spark_DL_mesh_layer_4_mat_override_Spark_4_2),
	GEO_CLOSE_NODE(),
	GEO_RETURN(),
};
const GeoLayout dedede_spark_geo[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_CULLING_RADIUS(200),
		GEO_OPEN_NODE(),
			GEO_SWITCH_CASE(0, dededeSpark_JJJ),
			GEO_OPEN_NODE(),
				GEO_NODE_START(),
				GEO_OPEN_NODE(),
					GEO_DISPLAY_LIST(LAYER_ALPHA, dedede_spark_Spark_DL_mesh_layer_4),
				GEO_CLOSE_NODE(),
				GEO_BRANCH(1, dedede_spark_Spark_Switch_opt1),
				GEO_BRANCH(1, dedede_spark_Spark_Switch_opt2),
				GEO_BRANCH(1, dedede_spark_Spark_Switch_opt3),
			GEO_CLOSE_NODE(),
		GEO_CLOSE_NODE(),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
