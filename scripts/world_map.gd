extends "res://scripts/screen_base.gd"

var dialog_layer: Control
var defeat_layer: Control

const MARKER_SIZE := Vector2(31, 31)

func _ready() -> void:
	criar_fundo(Color("dff2f2"))
	_construir_mapa()
	if GameState.pending_defeat:
		_mostrar_derrota()

func _construir_mapa() -> void:
	for region in Catalog.REGIONS:
		var layout: Dictionary = Catalog.MAP_LAYOUT[region["name"]]
		var shape := TextureRect.new()
		shape.texture = load(region["texture"]) as Texture2D
		shape.position = layout["shape_pos"]
		shape.size = layout["shape_size"]
		shape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var regiao_alcancada = region["name"] == GameState.selected_region
		for unlocked_id in GameState.unlocked_levels:
			var unlocked_data: Dictionary = Catalog.level_data(unlocked_id)
			if unlocked_data.get("region", "") == region["name"]:
				regiao_alcancada = true
				break
		if not regiao_alcancada:
			aplicar_material_cinza(shape)
			shape.modulate = Color(0.58, 0.62, 0.61, 0.94)
		else:
			shape.modulate = Color(1, 1, 1, 0.94)
		add_child(shape)

	_criar_marcadores()

	# O mapa não possui painel lateral nem retorno à seleção de região.
	# A pontuação é apresentada somente como texto, sem ícone.
	criar_rotulo(self, "Pontos: " + str(GameState.total_points), Vector2(24, 585), Vector2(250, 38), 20, Color("9b4e17"))

func _criar_marcadores() -> void:
	for level_id in GameState.unlocked_levels:
		var level: Dictionary = Catalog.level_data(level_id)
		if level.is_empty():
			continue
		var layout: Dictionary = Catalog.MAP_LAYOUT[level["region"]]
		var direction: String = str(level.get("direction", "Centro")).to_lower()
		var layout_key := "center"
		match direction:
			"norte": layout_key = "north"
			"sul": layout_key = "south"
			"leste": layout_key = "east"
			"oeste": layout_key = "west"
		var pos: Vector2 = layout.get(layout_key, layout["center"])
		var marker := TextureButton.new()
		# As coordenadas do catálogo representam o centro visual do nível.
		marker.size = MARKER_SIZE
		marker.position = pos - MARKER_SIZE * 0.5
		marker.ignore_texture_size = true
		marker.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		marker.texture_normal = load("res://assets/ui/marker_completed.png" if GameState.completed_levels.has(level_id) else "res://assets/ui/marker_available.png") as Texture2D
		marker.texture_hover = marker.texture_normal
		marker.tooltip_text = level["region"] + " — Nível " + level["name"]
		marker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if GameState.completed_levels.has(level_id):
			marker.disabled = true
			marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			marker.pressed.connect(_abrir_nivel.bind(level_id))
		add_child(marker)

func _abrir_nivel(level_id: String) -> void:
	var level: Dictionary = Catalog.level_data(level_id)
	if level.is_empty() or GameState.completed_levels.has(level_id):
		return
	GameState.selecionar_nivel(level_id)
	_mostrar_dialogo_nivel(level)

func _mostrar_dialogo_nivel(level: Dictionary) -> void:
	if is_instance_valid(dialog_layer):
		dialog_layer.queue_free()
	dialog_layer = Control.new()
	dialog_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dialog_layer)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.06, 0.04, 0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog_layer.add_child(shade)

	var panel := criar_painel(dialog_layer, Vector2(350, 150), Vector2(455, 350), Color("fff7e7"), 16, Color("75886b"))
	criar_rotulo(panel, level["region"] + " — Fase " + level["name"], Vector2(22, 15), Vector2(410, 44), 22, Color("294c36"), HORIZONTAL_ALIGNMENT_CENTER)
	var biome: Dictionary = Catalog.BIOMES[level["biome"]]
	criar_textura(panel, biome["icon"], Vector2(147, 67), Vector2(160, 125), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	criar_rotulo(panel, level["biome"], Vector2(22, 193), Vector2(410, 30), 18, Color("3f6248"), HORIZONTAL_ALIGNMENT_CENTER)
	criar_rotulo(panel, "Defenda a poluição!", Vector2(22, 222), Vector2(410, 27), 16, INK, HORIZONTAL_ALIGNMENT_CENTER)
	criar_botao(panel, "Jogar", Vector2(86, 287), Vector2(130, 43), _iniciar_nivel, 17)
	criar_botao(panel, "Cancelar", Vector2(239, 287), Vector2(130, 43), _fechar_dialogo, 16, Color("7c8276"))

func _iniciar_nivel() -> void:
	if is_instance_valid(dialog_layer):
		dialog_layer.queue_free()
	get_tree().change_scene_to_file("res://scenes/battle.tscn")

func _fechar_dialogo() -> void:
	if is_instance_valid(dialog_layer):
		dialog_layer.queue_free()

func _mostrar_derrota() -> void:
	defeat_layer = Control.new()
	defeat_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(defeat_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.04, 0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	defeat_layer.add_child(shade)
	var panel := criar_painel(defeat_layer, Vector2(345, 210), Vector2(460, 205), Color("fff3e7"), 16, Color("a05a35"))
	criar_rotulo(panel, "DERROTA", Vector2(30, 18), Vector2(400, 42), 30, Color("9a3e2b"), HORIZONTAL_ALIGNMENT_CENTER)
	criar_rotulo(panel, "Um inimigo atravessou a defesa.", Vector2(35, 72), Vector2(390, 48), 18, INK, HORIZONTAL_ALIGNMENT_CENTER)
	criar_botao(panel, "Continuar", Vector2(145, 145), Vector2(170, 42), _fechar_derrota, 17, Color("9a6038"))

func _fechar_derrota() -> void:
	GameState.dispensar_derrota()
	if is_instance_valid(defeat_layer):
		defeat_layer.queue_free()
