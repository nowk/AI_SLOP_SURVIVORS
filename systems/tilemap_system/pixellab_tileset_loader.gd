extends Node
class_name PixelLabTilesetLoader

## Loads and manages PixelLab-generated tilesets with proper Wang tile support
## Handles the 4x4 grid layout where each tile represents a corner configuration

static func load_diablo_tileset(tilemap: TileMap) -> void:
	print("🔥 Loading Diablo-style dungeon tileset!")
	
	# Load our high-quality PixelLab tileset
	var tileset_texture = load("res://assets/tilesets/diablo_dungeon_tileset.png")
	if not tileset_texture:
		push_error("Failed to load Diablo tileset!")
		return
	
	# Create or reset the tileset
	if not tilemap.tile_set:
		tilemap.tile_set = TileSet.new()
	
	# Set proper tile size (PixelLab generates at 32x32)
	tilemap.tile_set.tile_size = Vector2i(32, 32)
	
	# Remove old source if exists
	if tilemap.tile_set.has_source(0):
		tilemap.tile_set.remove_source(0)
	
	# Create atlas source for our tileset
	var atlas_source := TileSetAtlasSource.new()
	atlas_source.texture = tileset_texture
	atlas_source.texture_region_size = Vector2i(32, 32)
	
	# Create all 16 tiles (4x4 grid)
	# Each tile represents a specific corner configuration:
	# Bit 0: Top-left corner (1 = blood, 0 = stone)
	# Bit 1: Top-right corner
	# Bit 2: Bottom-left corner  
	# Bit 3: Bottom-right corner
	for y in range(4):
		for x in range(4):
			atlas_source.create_tile(Vector2i(x, y))
			
			# Get the tile index (0-15)
			var tile_index = y * 4 + x
			
			# Add custom data to tiles for easier lookup
			var tile_data := atlas_source.get_tile_data(Vector2i(x, y), 0)
			
			# Store the corner configuration in custom data
			tile_data.set_custom_data("corner_config", tile_index)
			
			# Mark fully stone tiles (index 0) as the base
			if tile_index == 0:
				tile_data.set_custom_data("is_base_stone", true)
			# Mark fully blood tiles (index 15) 
			elif tile_index == 15:
				tile_data.set_custom_data("is_full_blood", true)
	
	# Add the source to the tileset
	tilemap.tile_set.add_source(atlas_source, 0)
	
	# Configure physics layers if needed
	if tilemap.tile_set.get_physics_layers_count() == 0:
		tilemap.tile_set.add_physics_layer()
	
	# Configure custom data layers for our metadata
	if tilemap.tile_set.get_custom_data_layers_count() == 0:
		tilemap.tile_set.add_custom_data_layer()
		tilemap.tile_set.set_custom_data_layer_name(0, "corner_config")
		tilemap.tile_set.set_custom_data_layer_type(0, Variant.Type.TYPE_INT)
		
		tilemap.tile_set.add_custom_data_layer()
		tilemap.tile_set.set_custom_data_layer_name(1, "is_base_stone")
		tilemap.tile_set.set_custom_data_layer_type(1, Variant.Type.TYPE_BOOL)
		
		tilemap.tile_set.add_custom_data_layer()
		tilemap.tile_set.set_custom_data_layer_name(2, "is_full_blood")
		tilemap.tile_set.set_custom_data_layer_type(2, Variant.Type.TYPE_BOOL)
	
	print("✅ Diablo tileset loaded with 16 Wang tiles!")
	print("📊 Tilemap info: visible=", tilemap.visible, " z_index=", tilemap.z_index, " modulate=", tilemap.modulate)

## Gets the appropriate tile atlas coordinates based on corner configuration
static func get_tile_for_corners(top_left: bool, top_right: bool, bottom_left: bool, bottom_right: bool) -> Vector2i:
	# Calculate the tile index based on corner bits
	var index = 0
	if top_left: index |= 1
	if top_right: index |= 2  
	if bottom_left: index |= 4
	if bottom_right: index |= 8
	
	# Convert to grid coordinates
	var x = index % 4
	var y = int(index / 4.0)
	
	return Vector2i(x, y)

## Generates a dungeon using the Wang tile algorithm
static func generate_wang_tile_dungeon(tilemap: TileMap, size: Vector2i, blood_density: float = 0.3) -> void:
	# First, generate a terrain map (1 = blood, 0 = stone)
	var terrain_map = []
	for y in range(size.y + 1):  # +1 for vertices
		var row = []
		for x in range(size.x + 1):
			# Generate terrain at vertices
			var is_blood = randf() < blood_density
			
			# Add some clustering for more natural patterns
			if x > 0 and row[x-1]:
				is_blood = is_blood or (randf() < 0.6)
			if y > 0 and terrain_map[y-1][x]:
				is_blood = is_blood or (randf() < 0.6)
				
			row.append(is_blood)
		terrain_map.append(row)
	
	# Now place tiles based on vertex values
	for y in range(size.y):
		for x in range(size.x):
			# Sample terrain at 4 corners
			var tl = terrain_map[y][x]
			var tr = terrain_map[y][x + 1]
			var bl = terrain_map[y + 1][x]
			var br = terrain_map[y + 1][x + 1]
			
			# Get the appropriate tile
			var atlas_coords = get_tile_for_corners(tl, tr, bl, br)
			
			# Place the tile
			tilemap.set_cell(0, Vector2i(x, y), 0, atlas_coords)
	
	print("✅ Generated ", size.x, "x", size.y, " dungeon with Wang tiles!")
	var used_cells = tilemap.get_used_cells(0)
	print("🔢 Total tiles placed: ", used_cells.size())
	if used_cells.size() == 0:
		push_error("NO TILES WERE PLACED! Check tilemap configuration.")
