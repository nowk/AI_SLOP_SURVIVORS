extends Node
class_name BossSpawnerTest

## Test script for the advanced boss spawner system

func _ready():
	# Allow processing during pause for debug commands
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Wait a frame for everything to initialize
	await get_tree().process_frame
	
	print("🧪 BossSpawnerTest ready - debug commands enabled!")
	print("🎮 Debug Commands: . = Random Boss | , = List Bosses | / = Reset History")
	
	# Run tests for verification
	print("🧪 Running Boss Spawner Tests...")
	_run_tests()

func _run_tests():
	# Test 1: Check if spawner exists
	print("\n=== Test 1: Spawner Existence ===")
	var spawner = _get_boss_spawner()
	if spawner:
		print("✅ Boss spawner found")
		print("📊 Available bosses: %s" % str(_get_available_boss_ids(spawner)))
	else:
		print("❌ Boss spawner not found")
		return
	
	# Test 2: Check boss configurations
	print("\n=== Test 2: Boss Configurations ===")
	var boss_ids = _get_available_boss_ids(spawner)
	for boss_id in boss_ids:
		var config = spawner.get_boss_config(boss_id)
		if config:
			print("✅ %s: %s (%s)" % [boss_id, config.display_name, config.rarity])
		else:
			print("❌ Failed to get config for %s" % boss_id)
	
	# Test 3: Check spawn availability
	print("\n=== Test 3: Spawn Availability ===")
	var player = GameController.instance.player if GameController.instance else null
	var player_level = player.level if player else 1
	var available_mxp = 100  # Assume we have enough MXP
	
	var available_bosses = spawner.get_available_bosses(player_level, available_mxp)
	print("📈 Available bosses for level %d with %d MXP:" % [player_level, available_mxp])
	for boss_config in available_bosses:
		print("  - %s (weight: %.1f)" % [boss_config.display_name, boss_config.spawn_weight])
	
	# Test 4: Weighted selection
	print("\n=== Test 4: Weighted Selection ===")
	if not available_bosses.is_empty():
		var selected = spawner.get_weighted_random_boss(available_bosses)
		if selected:
			print("🎲 Random selection: %s" % selected.display_name)
		else:
			print("❌ Failed to select random boss")
	
	# Test 5: Statistics
	print("\n=== Test 5: Spawner Statistics ===")
	var stats = spawner.get_spawn_statistics()
	print("📊 Statistics: %s" % stats)
	
	print("\n✅ All tests completed!")

# Helper functions
func _get_boss_spawner() -> AdvancedBossSpawner:
	"""Get the boss spawner instance"""
	var game_controller = GameController.instance
	if not game_controller:
		return null
	
	return game_controller.get_node_or_null("AdvancedBossSpawner") as AdvancedBossSpawner

func _get_available_boss_ids(spawner: AdvancedBossSpawner) -> Array[String]:
	"""Get list of available boss IDs"""
	if not spawner:
		return []
	
	var ids: Array[String] = []
	for boss_id in spawner.boss_configs.keys():
		ids.append(boss_id)
	
	return ids

func _spawn_boss_by_vote(boss_id: String) -> Node:
	"""Spawn a boss from the voting system"""
	var spawner = _get_boss_spawner()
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

# Manual test functions that can be called from console or debug panel
func test_spawn_thor():
	"""Test spawning Thor boss"""
	print("🔨 Testing Thor spawn...")
	var result = _spawn_boss_by_vote("thor")
	if result:
		print("✅ Thor spawned successfully")
	else:
		print("❌ Thor spawn failed")

func test_spawn_zzran():
	"""Test spawning ZZran boss"""
	print("🔮 Testing ZZran spawn...")
	var result = _spawn_boss_by_vote("zzran")
	if result:
		print("✅ ZZran spawned successfully")
	else:
		print("❌ ZZran spawn failed")

func test_spawn_mika():
	"""Test spawning Mika boss"""
	print("⚔️ Testing Mika spawn...")
	var result = _spawn_boss_by_vote("mika")
	if result:
		print("✅ Mika spawned successfully")
	else:
		print("❌ Mika spawn failed")

func test_spawn_forsen():
	"""Test spawning Forsen boss"""
	print("🐴 Testing Forsen spawn...")
	var result = _spawn_boss_by_vote("forsen")
	if result:
		print("✅ Forsen spawned successfully")
	else:
		print("❌ Forsen spawn failed")

func test_spawn_custom_demon():
	"""Test spawning custom demon boss"""
	print("👹 Testing custom demon spawn...")
	var result = _spawn_boss_by_vote("custom_demon")
	if result:
		print("✅ Custom demon spawned successfully")
	else:
		print("❌ Custom demon spawn failed")

func test_spawn_random_boss():
	"""Test spawning a random boss"""
	print("🎲 Testing random boss spawn...")
	
	var spawner = _get_boss_spawner()
	if not spawner:
		print("❌ Boss spawner not found")
		return
	
	var boss_ids = _get_available_boss_ids(spawner)
	if boss_ids.is_empty():
		print("❌ No boss configs found")
		return
	
	# Pick a random boss
	var random_boss_id = boss_ids[randi() % boss_ids.size()]
	print("🎯 Randomly selected: %s" % random_boss_id)
	
	var result = _spawn_boss_by_vote(random_boss_id)
	if result:
		print("✅ Random boss (%s) spawned successfully" % random_boss_id)
	else:
		print("❌ Random boss (%s) spawn failed" % random_boss_id)

func list_all_bosses():
	"""List all available bosses with details"""
	print("\n📋 All Available Bosses:")
	var spawner = _get_boss_spawner()
	if not spawner:
		print("❌ Boss spawner not found")
		return
	
	var boss_ids = _get_available_boss_ids(spawner)
	
	if boss_ids.is_empty():
		print("❌ No bosses found")
		return
	
	for boss_id in boss_ids:
		var config = spawner.get_boss_config(boss_id)
		if config:
			print("  🔸 %s" % config.display_name)
			print("    - ID: %s" % config.id)
			print("    - Rarity: %s" % config.rarity)
			print("    - Description: %s" % config.description)
			print("    - Tags: %s" % ", ".join(config.tags))
		else:
			print("  ❌ %s (failed to load config)" % boss_id)

func reset_spawn_history():
	"""Reset all boss spawn history"""
	var spawner = _get_boss_spawner()
	if spawner:
		spawner.reset_spawn_history()
		print("🔄 Spawn history reset")
	else:
		print("❌ Spawner not found")

# Cheat commands for testing
func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_PERIOD:  # . to spawn random boss
				test_spawn_random_boss()
			KEY_COMMA:  # , to list all bosses
				list_all_bosses()
			KEY_SLASH:  # / to reset spawn history
				reset_spawn_history()

# Console command integration (if limbo_console is available)
func _get_console_commands() -> Dictionary:
	return {
		"boss_spawn_thor": Callable(self, "test_spawn_thor"),
		"boss_spawn_zzran": Callable(self, "test_spawn_zzran"),
		"boss_spawn_mika": Callable(self, "test_spawn_mika"),
		"boss_spawn_forsen": Callable(self, "test_spawn_forsen"),
		"boss_spawn_demon": Callable(self, "test_spawn_custom_demon"),
		"boss_list": Callable(self, "list_all_bosses"),
		"boss_reset": Callable(self, "reset_spawn_history")
	}
