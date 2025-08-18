extends Node
class_name BossSpawnerIntegration

## Integration helper for the advanced boss spawner system

static func add_boss_to_game_controller():
	"""Add the boss spawner to the game controller if it doesn't exist"""
	var game_controller = GameController.instance
	if not game_controller:
		print("❌ GameController not found")
		return
	
	var existing_spawner = game_controller.get_node_or_null("AdvancedBossSpawner")
	if existing_spawner:
		print("✅ AdvancedBossSpawner already exists")
		return
	
	var spawner = AdvancedBossSpawner.new()
	spawner.name = "AdvancedBossSpawner"
	game_controller.add_child(spawner)
	print("✅ AdvancedBossSpawner added to GameController")

static func get_boss_spawner() -> AdvancedBossSpawner:
	"""Get the boss spawner instance"""
	var game_controller = GameController.instance
	if not game_controller:
		return null
	
	return game_controller.get_node_or_null("AdvancedBossSpawner") as AdvancedBossSpawner

static func spawn_boss_by_vote(boss_id: String) -> Node:
	"""Spawn a boss from the voting system"""
	var spawner = get_boss_spawner()
	if not spawner:
		print("❌ Boss spawner not found")
		return null
	
	# Get a safe spawn position near the player
	var player = GameController.instance.player
	var spawn_pos = Vector2.ZERO
	
	if player:
		spawn_pos = Vector2(
			player.global_position.x + randf_range(-300, 300),
			player.global_position.y + randf_range(-300, 300)
		)
	
	return spawner.spawn_boss(boss_id, spawn_pos)

static func get_available_boss_ids() -> Array[String]:
	"""Get list of available boss IDs"""
	var spawner = get_boss_spawner()
	if not spawner:
		return []
	
	var ids: Array[String] = []
	for boss_id in spawner.boss_configs.keys():
		ids.append(boss_id)
	
	return ids

static func get_boss_display_info(boss_id: String) -> Dictionary:
	"""Get display information for a boss"""
	var spawner = get_boss_spawner()
	if not spawner:
		return {}
	
	var config = spawner.get_boss_config(boss_id)
	if not config:
		return {}
	
	return {
		"id": config.id,
		"name": config.name,
		"display_name": config.display_name,
		"description": config.description,
		"rarity": config.rarity,
		"rarity_color": config.get_rarity_color(),
		"icon": config.icon_texture,
		"tags": config.tags
	}

static func create_custom_boss_config(id: String, name: String, display_name: String = "", description: String = "") -> BossConfig:
	"""Create a new custom boss configuration"""
	var config = BossConfig.new()
	config.id = id
	config.name = name
	config.display_name = display_name if display_name != "" else name
	config.description = description
	
	# Set reasonable defaults
	config.base_health = 100.0
	config.base_damage = 10.0
	config.move_speed = 50.0
	config.attack_range = 80.0
	config.attack_cooldown = 2.0
	config.collision_radius = 25.0
	
	config.rarity = "common"
	config.spawn_weight = 1.0
	config.max_spawns_per_session = 1
	config.required_mxp_threshold = 0
	config.min_player_level = 1
	
	config.scale_multiplier = 1.0
	config.color_tint = Color.WHITE
	config.glow_effect = false
	config.spawn_effect_color = Color.WHITE
	
	config.ai_type = "aggressive"
	config.charge_distance = 200.0
	config.retreat_distance = 50.0
	config.aggro_range = 300.0
	
	config.xp_multiplier = 2.0
	config.mxp_bonus = 5
	
	return config

static func save_boss_config(config: BossConfig):
	"""Save a boss configuration to file"""
	var save_path = "res://data/boss_configs/%s.tres" % config.id
	var result = ResourceSaver.save(config, save_path)
	if result == OK:
		print("✅ Boss config saved: %s" % save_path)
	else:
		print("❌ Failed to save boss config: %s" % save_path)

static func load_boss_config(id: String) -> BossConfig:
	"""Load a boss configuration from file"""
	var load_path = "res://data/boss_configs/%s.tres" % id
	if ResourceLoader.exists(load_path):
		return load(load_path) as BossConfig
	return null

## Example usage functions for testing

static func create_example_custom_boss():
	"""Example of creating a custom boss"""
	var config = create_custom_boss_config(
		"custom_demon",
		"Demon Lord",
		"👹 Demon Lord - Infernal Tyrant",
		"A powerful demon boss with fire abilities"
	)
	
	# Customize the boss
	config.base_health = 250.0
	config.base_damage = 18.0
	config.move_speed = 45.0
	config.rarity = "legendary"
	config.spawn_weight = 0.7
	config.required_mxp_threshold = 75
	config.min_player_level = 5
	
	config.color_tint = Color(1.0, 0.2, 0.2)  # Red tint
	config.glow_effect = true
	config.particle_effect = "fire"
	config.spawn_effect_color = Color(1.0, 0.3, 0.0)
	
	config.ai_type = "spell_caster"
	config.special_behavior = "fire_aura"
	
	config.xp_multiplier = 3.5
	config.mxp_bonus = 12
	config.special_drops = Array[String](["demon_essence", "infernal_core", "fire_crystal"])
	
	config.tags = Array[String](["boss", "demon", "fire", "legendary"])
	
	# Save the configuration
	save_boss_config(config)
	
	# Add to spawner if it exists
	var spawner = get_boss_spawner()
	if spawner:
		spawner.boss_configs[config.id] = config
		spawner.spawn_history[config.id] = 0
		print("✅ Custom demon boss added to spawner")

static func test_spawn_custom_boss():
	"""Test spawning the custom boss"""
	var spawner = get_boss_spawner()
	if not spawner:
		print("❌ Boss spawner not found")
		return
	
	if not spawner.boss_configs.has("custom_demon"):
		create_example_custom_boss()
	
	var result = spawn_boss_by_vote("custom_demon")
	if result:
		print("✅ Custom demon boss spawned successfully")
	else:
		print("❌ Failed to spawn custom demon boss")
