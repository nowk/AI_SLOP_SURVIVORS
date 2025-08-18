extends CanvasLayer
class_name EnemyNameplateManager

## OPTIMIZED NAMEPLATE SYSTEM
## Only shows names for the nearest N enemies to prevent UI performance issues
## Uses object pooling for Label nodes to avoid constant creation/destruction

static var instance: EnemyNameplateManager

# Settings
const MAX_VISIBLE_NAMEPLATES: int = 25  # Only show nearest 25 enemy names
const NAMEPLATE_DISTANCE: float = 300.0  # Max distance to show nameplates
const UPDATE_INTERVAL: float = 0.1  # Update nameplates 10 times per second

# Nameplate pool
var nameplate_pool: Array[Label] = []
var active_nameplates: Dictionary = {}  # enemy_id -> Label
var nameplate_timer: float = 0.0

# Camera reference for screen positioning
var camera: Camera2D

func _ready():
	instance = self
	layer = 10  # Render above game content
	
	# Create nameplate pool
	_create_nameplate_pool()
	
	print("🏷️ Enemy Nameplate Manager initialized - max visible: %d" % MAX_VISIBLE_NAMEPLATES)

func _create_nameplate_pool():
	# Pre-create Label nodes for performance
	for i in range(MAX_VISIBLE_NAMEPLATES):
		var nameplate = _create_nameplate()
		nameplate.visible = false
		add_child(nameplate)
		nameplate_pool.append(nameplate)

func _create_nameplate() -> Label:
	var label = Label.new()
	
	# Style the nameplate
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Add background for better readability
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.7)  # Semi-transparent black
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4
	bg.corner_radius_bottom_right = 4
	bg.content_margin_left = 4
	bg.content_margin_right = 4
	bg.content_margin_top = 2
	bg.content_margin_bottom = 2
	label.add_theme_stylebox_override("normal", bg)
	
	return label

func _process(delta: float):
	nameplate_timer += delta
	if nameplate_timer >= UPDATE_INTERVAL:
		nameplate_timer = 0.0
		_update_nameplates()

func _update_nameplates():
	if not EnemyManagerV2.instance:
		return
	
	# Get camera reference
	if not camera and GameController.instance and GameController.instance.player:
		camera = GameController.instance.player.get_node_or_null("Camera2D")
	
	if not camera:
		return
	
	var player_pos = camera.get_screen_center_position()
	
	# Find nearest enemies for nameplates
	var nearest_enemies = _get_nearest_enemies(player_pos)
	
	# Hide all current nameplates
	_hide_all_nameplates()
	
	# Show nameplates for nearest enemies
	_show_nameplates_for_enemies(nearest_enemies)

func _get_nearest_enemies(player_pos: Vector2) -> Array:
	var enemy_manager = EnemyManagerV2.instance
	var candidates: Array = []
	
	# Collect all alive enemies with their distances
	var array_size = min(enemy_manager.positions.size(), enemy_manager.alive_flags.size())
	for i in range(array_size):
		if enemy_manager.alive_flags[i] == 0:
			continue
		
		var enemy_pos = enemy_manager.positions[i]
		var distance = player_pos.distance_to(enemy_pos)
		
		# Skip if too far away
		if distance > NAMEPLATE_DISTANCE:
			continue
		
		candidates.append({
			"id": i,
			"distance": distance,
			"position": enemy_pos,
			"username": enemy_manager.chatter_usernames[i],
			"color": enemy_manager.chatter_colors[i]
		})
	
	# Sort by distance and take nearest N
	candidates.sort_custom(func(a, b): return a.distance < b.distance)
	
	# Return only the nearest ones up to our limit
	var result_count = min(candidates.size(), MAX_VISIBLE_NAMEPLATES)
	return candidates.slice(0, result_count)

func _hide_all_nameplates():
	# Return all active nameplates to pool
	for enemy_id in active_nameplates:
		var nameplate = active_nameplates[enemy_id] as Label
		nameplate.visible = false
		nameplate_pool.append(nameplate)
	
	active_nameplates.clear()

func _show_nameplates_for_enemies(enemies: Array):
	for enemy_data in enemies:
		if nameplate_pool.is_empty():
			break  # No more nameplates available
		
		var enemy_id = enemy_data.id
		var enemy_pos = enemy_data.position as Vector2
		var username = enemy_data.username as String
		var color = enemy_data.color as Color
		
		# Get nameplate from pool
		var nameplate = nameplate_pool.pop_back() as Label
		active_nameplates[enemy_id] = nameplate
		
		# Configure nameplate
		nameplate.text = username
		nameplate.modulate = color
		nameplate.visible = true
		
		# Position nameplate above enemy
		var screen_pos = _world_to_screen_position(enemy_pos)
		nameplate.position = screen_pos + Vector2(0, -30)  # Above enemy
		
		# Ensure nameplate stays on screen
		_clamp_nameplate_to_screen(nameplate)

func _world_to_screen_position(world_pos: Vector2) -> Vector2:
	if not camera:
		return Vector2.ZERO
	
	var viewport = get_viewport()
	if not viewport:
		return Vector2.ZERO
	
	# Convert world position to screen position (Godot 4 compatible method)
	# Use the camera to transform from global to local, then adjust for viewport
	var camera_center = viewport.get_visible_rect().size * 0.5
	var camera_pos = camera.global_position
	var screen_pos = (world_pos - camera_pos) * camera.zoom + camera_center
	
	return screen_pos

func _clamp_nameplate_to_screen(nameplate: Label):
	var viewport_size = get_viewport().get_visible_rect().size
	var nameplate_size = nameplate.get_theme_font("font").get_string_size(
		nameplate.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		nameplate.get_theme_font_size("font_size")
	)
	
	# Clamp to screen bounds
	nameplate.position.x = clamp(nameplate.position.x, 0, viewport_size.x - nameplate_size.x)
	nameplate.position.y = clamp(nameplate.position.y, 0, viewport_size.y - nameplate_size.y)

# Public API
func set_max_visible_nameplates(count: int):
	if count == MAX_VISIBLE_NAMEPLATES:
		return
	
	# This would require rebuilding the pool - for now just warn
	print("⚠️ Changing max visible nameplates requires restart")

func set_nameplate_distance(_distance: float):
	# This would require changing the constant - for now just warn
	print("⚠️ Changing nameplate distance requires restart")

func enable_nameplates(enabled: bool):
	visible = enabled
	if not enabled:
		_hide_all_nameplates()

func get_stats() -> Dictionary:
	return {
		"active_nameplates": active_nameplates.size(),
		"available_pool": nameplate_pool.size(),
		"max_visible": MAX_VISIBLE_NAMEPLATES
	}

# Debug functions - CanvasLayer can't draw directly
func enable_debug_visualization(enabled: bool):
	# TODO: Could create a separate Control node for debug drawing if needed
	print("🔍 Nameplate debug visualization: %s" % ("enabled" if enabled else "disabled"))
