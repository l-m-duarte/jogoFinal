extends Node
## Estado da campanha em memória. O planejamento pede expressamente que não haja save.

var campaign_started: bool = false
var selected_region: String = ""
var current_level_id: String = ""
var unlocked_levels: Array[String] = []
var completed_levels: Array[String] = []
var inventory: Array[String] = ["castanheira", "coracaoDaNatureza"]
var total_points: int = 0
var pending_defeat: bool = false
var last_reward: Array = []
var last_level_points: int = 0

func iniciar_campanha(region_name: String) -> void:
	campaign_started = true
	selected_region = region_name
	current_level_id = ""
	unlocked_levels.clear()
	completed_levels.clear()
	inventory = ["castanheira", "coracaoDaNatureza"]
	total_points = 0
	pending_defeat = false
	last_reward.clear()
	last_level_points = 0
	var center_id := _center_level_id(region_name)
	if center_id != "":
		unlocked_levels.append(center_id)

func _center_level_id(region_name: String) -> String:
	match region_name:
		"Norte": return "norte_centro"
		"Nordeste": return "nordeste_centro"
		"Centro-Oeste": return "centro_oeste_centro"
		"Sudeste": return "sudeste_centro"
		"Sul": return "sul_centro"
	return ""

func selecionar_nivel(level_id: String) -> void:
	if unlocked_levels.has(level_id) and not completed_levels.has(level_id):
		current_level_id = level_id

func pegar_recompensas(level_id: String) -> Array:
	var reward_list: Array = []
	var level: Dictionary = Catalog.level_data(level_id)
	for reward in level.get("rewards", []):
		if reward.get("type", "") == "level":
			var new_level: String = reward.get("id", "")
			if not unlocked_levels.has(new_level):
				unlocked_levels.append(new_level)
				reward_list.append({"type":"level", "id":new_level})
		elif reward.get("type", "") == "plant":
			var new_plant: String = reward.get("id", "")
			if not inventory.has(new_plant):
				inventory.append(new_plant)
				reward_list.append({"type":"plant", "id":new_plant})
	return reward_list

func concluir_nivel(level_id: String) -> Array:
	if completed_levels.has(level_id):
		return []
	var level: Dictionary = Catalog.level_data(level_id)
	completed_levels.append(level_id)
	last_level_points = int(level.get("points", 0))
	total_points += last_level_points
	last_reward = pegar_recompensas(level_id)
	return last_reward

func perder_nivel() -> void:
	pending_defeat = true
	current_level_id = ""

func dispensar_derrota() -> void:
	pending_defeat = false
