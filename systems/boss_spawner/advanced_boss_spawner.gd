extends Node
class_name AdvancedBossSpawner

## Advanced boss spawning system using GDScript resource configurations

signal boss_spawned(boss_id: String, boss_node: Node)
signal boss_spawn_failed(boss_id: String, reason: String)

static var instance: AdvancedBossSpawner

# Configuration storage
var boss_configs: Dictionary = {}
var spawn_history: Dictionary = {}  # boss_id -> spawn_count
var active_bosses: Dictionary = {}  # boss_id -> boss_node

# Spawning settings
@export var enable_debug_logging: bool = true
@export var max_concurrent_bosses: int = 3
@export var spawn_safety_margin: float = 100.0

func _ready():
	print("🚀 AdvancedBossSpawner._ready() called!")
	instance = self
	name = "AdvancedBossSpawner"
	
	print("🔧 About to load boss configurations...")
	# Load all boss configurations
	_load_boss_configs()
	
	print("🎯 AdvancedBossSpawner initialized with %d boss configs" % boss_configs.size())
	print("📋 Boss config keys: %s" % boss_configs.keys())

func _load_boss_configs():
	# Load from resources directory
	var boss_configs_path = "res://data/boss_configs/"
	
	print("🔍 Attempting to load boss configs from: %s" % boss_configs_path)
	
	# Try multiple directory existence checks
	var dir_exists_1 = DirAccess.dir_exists_absolute(boss_configs_path)
	var dir_exists_2 = ResourceLoader.exists(boss_configs_path)
	var dir_access = DirAccess.open(boss_configs_path)
	
	print("📊 Directory existence checks:")
	print("  - DirAccess.dir_exists_absolute(): %s" % dir_exists_1)
	print("  - ResourceLoader.exists(): %s" % dir_exists_2)
	print("  - DirAccess.open() success: %s" % (dir_access != null))
	
	# Check if directory exists
	if not dir_exists_1:
		print("❌ Boss configs directory not found: %s" % boss_configs_path)
		print("💡 Please create boss configuration files in: %s" % boss_configs_path)
		# Still try to continue with direct file loading
	else:
		print("✅ Boss configs directory exists")
	
	# Load all .tres files in the directory
	var dir = DirAccess.open(boss_configs_path)
	if dir:
		print("✅ Successfully opened directory")
		dir.list_dir_begin()
		var file_name = dir.get_next()
		var files_found = 0
		
		print("🔍 Scanning for .tres files...")
		while file_name != "":
			print("📁 Found file: %s" % file_name)
			files_found += 1
			
			if file_name.ends_with(".tres"):
				print("🎯 Processing .tres file: %s" % file_name)
				var config_path = boss_configs_path + file_name
				print("📍 Full path: %s" % config_path)
				
				var config = load(config_path) as BossConfig
				
				if config:
					boss_configs[config.id] = config
					spawn_history[config.id] = 0
					print("✅ Loaded boss config: %s (%s)" % [config.id, config.display_name])
				else:
					print("❌ Failed to load boss config: %s" % config_path)
			
			file_name = dir.get_next()
		
		dir.list_dir_end()
		print("📊 Total files found: %d" % files_found)
	else:
		print("❌ Failed to open directory: %s" % boss_configs_path)
	
	# Always try direct file loading as fallback/primary method
	print("🧪 Testing direct file loading...")
	var test_files = ["thor.tres", "mika.tres", "forsen.tres", "zzran.tres"]
	for test_file in test_files:
		var test_path = boss_configs_path + test_file
		print("🔍 Testing: %s" % test_path)
		
		# Try multiple loading methods
		var file_exists_1 = ResourceLoader.exists(test_path)
		var file_exists_2 = FileAccess.file_exists(test_path)
		
		print("  📋 File existence checks for %s:" % test_file)
		print("    - ResourceLoader.exists(): %s" % file_exists_1)
		print("    - FileAccess.file_exists(): %s" % file_exists_2)
		
		if file_exists_1:
			print("✅ File exists in resource system: %s" % test_file)
			var test_config = load(test_path) as BossConfig
			if test_config:
				print("✅ Successfully loaded: %s (%s)" % [test_config.id, test_config.display_name])
				# Add to configs
				boss_configs[test_config.id] = test_config
				spawn_history[test_config.id] = 0
			else:
				print("❌ Failed to cast to BossConfig: %s" % test_file)
				# Try loading without casting
				var raw_resource = load(test_path)
				print("    Raw resource type: %s" % type_string(typeof(raw_resource)))
				if raw_resource:
					print("    Raw resource class: %s" % raw_resource.get_class())
		else:
			print("❌ File not found in resource system: %s" % test_file)
	
	# Final report
	if boss_configs.is_empty():
		print("⚠️ No boss configurations found after all attempts!")
		print("💡 Check if .tres files are properly formatted and saved in: %s" % boss_configs_path)
	else:
		print("🎉 Successfully loaded %d boss configurations!" % boss_configs.size())

# Removed hardcoded configuration functions - now loading from .tres files only

## Main spawning functions

func get_available_bosses(player_level: int, available_mxp: int) -> Array[BossConfig]:
	var available: Array[BossConfig] = []
	
	for boss_id in boss_configs.keys():
		var config = boss_configs[boss_id] as BossConfig
		if config.is_spawn_allowed(spawn_history[boss_id], player_level, available_mxp):
			available.append(config)
	
	return available

func get_boss_config(boss_id: String) -> BossConfig:
	return boss_configs.get(boss_id)

func spawn_boss(boss_id: String, position: Vector2 = Vector2.ZERO) -> Node:
	print("🚀 Attempting to spawn boss: %s at %s" % [boss_id, position])
	
	var config = get_boss_config(boss_id)
	if not config:
		print("❌ Boss config not found for: %s" % boss_id)
		print("📋 Available boss configs: %s" % boss_configs.keys())
		boss_spawn_failed.emit(boss_id, "Configuration not found")
		return null
	
	print("✅ Found boss config: %s" % config.display_name)
	
	# Check concurrent boss limit
	if active_bosses.size() >= max_concurrent_bosses:
		boss_spawn_failed.emit(boss_id, "Max concurrent bosses reached")
		return null
	
	# Get safe spawn position
	var spawn_pos = position
	if spawn_pos == Vector2.ZERO:
		var player = GameController.instance.player
		if player:
			spawn_pos = config.get_spawn_position_near_player(player.global_position)
		else:
			spawn_pos = Vector2(randf_range(-200, 200), randf_range(-200, 200))
	
	# Spawn using V2 system
	var boss_node = _spawn_boss_v2(config, spawn_pos)
	
	if boss_node:
		# Track the boss
		active_bosses[boss_id] = boss_node
		spawn_history[boss_id] += 1
		
		# Connect death signal for cleanup
		if boss_node.has_signal("died"):
			boss_node.died.connect(_on_boss_died.bind(boss_id))
		
		boss_spawned.emit(boss_id, boss_node)
		
		if enable_debug_logging:
			print("🎯 Boss spawned: %s at %s" % [config.display_name, spawn_pos])
	
	return boss_node

func _spawn_boss_v2(config: BossConfig, position: Vector2) -> Node:
	# Integration with existing V2 enemy system
	if not EnemyManagerV2.instance:
		print("❌ EnemyManagerV2 not found!")
		return null
	
	# Map boss config to enemy type (this is temporary - should be improved)
	var enemy_type = _get_enemy_type_from_config(config)
	var boss_color = config.color_tint
	var boss_name = config.name + "_Boss"
	
	# Spawn through V2 system
	var boss_id = EnemyManagerV2.instance.spawn_enemy(enemy_type, position, boss_name, boss_color)
	
	if boss_id >= 0:
		# Apply boss modifications to the V2 entity
		_apply_boss_modifications_v2(boss_id, config)
		print("✅ V2 Boss spawned with entity ID: %d" % boss_id)
		
		# Create a dummy node to represent the boss spawn success
		# V2 system doesn't return node references, so we create a placeholder
		var dummy_node = Node.new()
		dummy_node.name = "V2Boss_%s_%d" % [config.id, boss_id]
		dummy_node.set_meta("v2_entity_id", boss_id)
		dummy_node.set_meta("boss_config", config)
		return dummy_node
	else:
		print("❌ V2 Boss spawn failed with ID: %d" % boss_id)
	
	return null

func _get_enemy_type_from_config(config: BossConfig) -> int:
	# Map boss IDs to V2 enemy types (0=rat, 1=succubus, 2=woodland_joe, 3=thor_enemy, 4=mika_boss, 5=forsen_boss, 6=zzran_boss)
	match config.id:
		"thor": return 3  # thor_enemy
		"mika": return 4  # mika_boss
		"forsen": return 5  # forsen_boss
		"zzran": return 6  # zzran_boss
		_: return 0  # rat (fallback)

func _apply_boss_modifications_v2(enemy_id: int, config: BossConfig):
	if not EnemyManagerV2.instance:
		return
	
	# Apply boss stats through V2 system
	# This would need to be expanded based on V2 system capabilities
	var enemy_manager = EnemyManagerV2.instance
	
	# Apply health scaling
	if enemy_manager.has_method("set_enemy_health"):
		enemy_manager.set_enemy_health(enemy_id, config.base_health)
	
	# Apply damage scaling
	if enemy_manager.has_method("set_enemy_damage"):
		enemy_manager.set_enemy_damage(enemy_id, config.base_damage)
	
	# Apply speed scaling
	if enemy_manager.has_method("set_enemy_speed"):
		enemy_manager.set_enemy_speed(enemy_id, config.move_speed)

func _on_boss_died(boss_id: String):
	if active_bosses.has(boss_id):
		active_bosses.erase(boss_id)
		if enable_debug_logging:
			print("💀 Boss died: %s" % boss_id)

## Utility functions

func get_weighted_random_boss(available_bosses: Array[BossConfig]) -> BossConfig:
	if available_bosses.is_empty():
		return null
	
	var total_weight = 0.0
	for config in available_bosses:
		total_weight += config.spawn_weight
	
	var random_value = randf() * total_weight
	var current_weight = 0.0
	
	for config in available_bosses:
		current_weight += config.spawn_weight
		if random_value <= current_weight:
			return config
	
	return available_bosses[0]  # Fallback

func get_spawn_statistics() -> Dictionary:
	return {
		"total_configs": boss_configs.size(),
		"active_bosses": active_bosses.size(),
		"spawn_history": spawn_history.duplicate(),
		"max_concurrent": max_concurrent_bosses
	}

func reset_spawn_history():
	for boss_id in spawn_history.keys():
		spawn_history[boss_id] = 0
	active_bosses.clear()
	if enable_debug_logging:
		print("🔄 Boss spawn history reset")
