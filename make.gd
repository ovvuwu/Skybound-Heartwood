extends SceneTree
func _initialize():
	var ts=TileSet.new()
	ts.tile_size=Vector2i(40,40)
	ts.add_physics_layer()
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0,'role')
	ts.set_custom_data_layer_type(0,TYPE_STRING)
	var atlas=TileSetAtlasSource.new()
	atlas.texture=load('res://frontier.png')
	atlas.texture_region_size=ts.tile_size
	ts.add_source(atlas,0)
	for j in 1:
		ts.add_terrain_set()
		ts.set_terrain_set_mode(j,TileSet.TERRAIN_MODE_MATCH_SIDES)
		ts.add_terrain(j)
		ts.set_terrain_name(j,0,['Fogwood','Glacier','Foundry'][j])
		ts.set_terrain_color(j,0,[Color.LIME_GREEN,Color.CYAN,Color.ORANGE][j])
		for i in 48:
			var at=Vector2i(i%16,j*3+i/16)
			atlas.create_tile(at)
			var data=atlas.get_tile_data(at,0)
			var role='solid'
			if i>=32: role=['fern','flower','grass','crystal','shard','vine','lamp','direction','spikes','crumble','bridge','heat','lava','flag','support','gem'][i-32]
			data.set_custom_data('role',role)
			if i<32 or i in [41,42,43]:
				data.add_collision_polygon(0)
				var y=4 if i==42 else 20
				data.set_collision_polygon_points(0,0,PackedVector2Array([Vector2(-20,-20),Vector2(20,-20),Vector2(20,y),Vector2(-20,y)]))
				if i==42: data.set_collision_polygon_one_way(0,0,true)
			if i<16:
				data.terrain_set=j
				data.terrain=0
				for bit in 4:
					if i&(1<<bit): data.set_terrain_peering_bit([TileSet.CELL_NEIGHBOR_TOP_SIDE,TileSet.CELL_NEIGHBOR_RIGHT_SIDE,TileSet.CELL_NEIGHBOR_BOTTOM_SIDE,TileSet.CELL_NEIGHBOR_LEFT_SIDE][bit],0)
	print(ResourceSaver.save(ts,'res://frontier.tres'))
	quit()
