extends "res://scripts/screen_base.gd"
## Tabuleiro e ciclo de jogo. A lógica fica aqui para que as regras de Quadrado,
## Tabuleiro, Nivel e GerenciadorNivel sejam fáceis de localizar e modificar.

const REFERENCE_VIEWPORT_SIZE := Vector2(1152.0, 648.0)
const STARTING_CURRENCY := 150
const BRISINHA_DISSIPATION_SECONDS := 1.25
# Cada planta que dispara define projectile_max_dimension em Catalog.PLANTS.
# O valor limita, em pixels do viewport-base, o maior eixo do Sprite2D do projétil.
const INITIAL_ENEMY_SPAWN_DELAY := 30.0
const FOG_DECORATION_Z_INDEX := 5
const FOG_OVERLAY_Z_INDEX := 10
const UI_OVERLAY_Z_INDEX := 30

# Limites exatos da grade desenhada em cada fundo, medidos na resolução-base 1152x648.
# O ponto final é a borda externa da última célula (não o seu centro).
const BOARD_BOUNDS_BY_BIOME := {
	"Cerrado": {"start": Vector2(222.0, 181.0), "end": Vector2(930.0, 517.0)},
	"Mata Atlântica": {"start": Vector2(220.0, 181.0), "end": Vector2(939.0, 518.0)},
	"Amazônia": {"start": Vector2(219.0, 179.0), "end": Vector2(931.0, 581.0)},
	"Pantanal": {"start": Vector2(222.0, 181.0), "end": Vector2(930.0, 518.0)},
	"Pampas": {"start": Vector2(222.0, 181.0), "end": Vector2(930.0, 518.0)},
	"Caatinga": {"start": Vector2(222.0, 181.0), "end": Vector2(930.0, 517.0)},
}

var cell_size: Vector2 = Vector2(78.67, 67.2)
var board_origin: Vector2 = Vector2(222.0, 181.0)
var board_size: Vector2 = Vector2(708.0, 336.0)

var nivel: Dictionary = {}
var modo: String = ""
var linhas: int = 5
var colunas: int = 9
var tabuleiro: Array = []
var plantas: Array = []
var inimigos: Array = []
var projeteis: Array = []
var folhinhas: Array = []
var cartas_hud: Array = []
var baralho: Array[String] = []
var selecao_baralho: Array[String] = []
var planta_selecionada: String = ""
var restante_inimigos: Dictionary = {}
var total_restante: int = 0
var pontos_folhas: int = STARTING_CURRENCY
var primeiro_spawn_liberado: bool = false
var tempo_folhinha: float = 10.0
var tempo_contagem: float = 3.0
var tempo_jogo: float = 0.0
var board_root: Control
var fog_layer: Control
var preview: TextureRect
var contador_folhas: Label
var countdown_overlay: Control
var deck_overlay: Control
var result_overlay: Control
var game_over: bool = false

func _ready() -> void:
	randomize()
	nivel = Catalog.level_data(GameState.current_level_id).duplicate(true)
	if nivel.is_empty():
		get_tree().change_scene_to_file("res://scenes/world_map.tscn")
		return
	linhas = int(nivel.get("rows", 5))
	colunas = int(nivel.get("cols", 9))
	_configurar_geometria()
	var candidatos: Array[String] = []
	for plant_id in GameState.inventory:
		if not candidatos.has(plant_id):
			candidatos.append(plant_id)
	for plant_id in nivel.get("plants", []):
		if not candidatos.has(plant_id):
			candidatos.append(plant_id)
	criar_fundo(Color("203d37"))
	_carregar_fundo_bioma()
	if candidatos.size() > 7:
		modo = "selecao"
		_mostrar_selecao_de_plantas(candidatos)
	else:
		baralho = candidatos
		_iniciar_tabuleiro()

func _configurar_geometria() -> void:
	var viewport_size := get_viewport_rect().size
	var bounds: Dictionary = BOARD_BOUNDS_BY_BIOME.get(nivel.get("biome", "Cerrado"), BOARD_BOUNDS_BY_BIOME["Cerrado"])
	var scale_factor: Vector2 = viewport_size / REFERENCE_VIEWPORT_SIZE
	var board_start: Vector2 = bounds["start"]
	var board_finish: Vector2 = bounds["end"]
	board_origin = board_start * scale_factor
	var board_end: Vector2 = board_finish * scale_factor
	board_size = board_end - board_origin
	# A célula é calculada separadamente nos eixos X e Y: os fundos não
	# desenham células perfeitamente quadradas, e cada bioma tem limites próprios.
	cell_size = Vector2(board_size.x / max(1, colunas), board_size.y / max(1, linhas))

func _process(delta: float) -> void:
	if modo == "contagem":
		tempo_contagem -= delta
		if is_instance_valid(countdown_overlay):
			var label: Label = countdown_overlay.get_node_or_null("CountdownLabel") as Label
			if label:
				label.text = str(max(1, int(ceil(tempo_contagem))))
		if tempo_contagem <= 0.0:
			if is_instance_valid(countdown_overlay):
				countdown_overlay.queue_free()
			modo = "jogando"
			# O cronômetro de 30 segundos começa somente quando a contagem
			# termina e a fase passa efetivamente ao estado jogável.
			tempo_jogo = 0.0
		return
	if modo != "jogando" or game_over:
		return
	tempo_jogo += delta
	if not primeiro_spawn_liberado and tempo_jogo >= INITIAL_ENEMY_SPAWN_DELAY:
		primeiro_spawn_liberado = true
		criarInimigo()
	_atualizar_cooldowns(delta)
	comportamentoPlantas(delta)
	_atualizar_brisinhas(delta)
	comportamentoInimigos(delta)
	_atualizar_projeteis(delta)
	_atualizar_folhinhas(delta)
	_atualizar_preview()
	_atualizar_contador_folhas()
	_verificar_vitoria()

func _input(event: InputEvent) -> void:
	if modo == "jogando" and event is InputEventMouseMotion:
		_atualizar_preview()

func _carregar_fundo_bioma() -> void:
	var biome: Dictionary = Catalog.BIOMES[nivel["biome"]]
	var bg := TextureRect.new()
	bg.texture = load(biome["background"]) as Texture2D
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 1)

func _mostrar_selecao_de_plantas(candidatos: Array[String]) -> void:
	deck_overlay = Control.new()
	deck_overlay.z_index = UI_OVERLAY_Z_INDEX
	deck_overlay.z_as_relative = false
	deck_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(deck_overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.06, 0.04, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deck_overlay.add_child(shade)
	var panel := criar_painel(deck_overlay, Vector2(65, 45), Vector2(1022, 550), Color("a84f13"), 12, Color("6f360f"))
	criar_rotulo(panel, "SELEÇÃO DE PLANTAS", Vector2(25, 12), Vector2(970, 43), 29, Color("fff0c8"), HORIZONTAL_ALIGNMENT_CENTER)
	criar_rotulo(panel, "Escolha exatamente 7 cartas para esta fase", Vector2(25, 53), Vector2(970, 30), 18, Color("fff0c8"), HORIZONTAL_ALIGNMENT_CENTER)
	var start_x := 30.0
	var start_y := 113.0
	var slot_w := 190.0
	var slot_h := 145.0
	for index in range(candidatos.size()):
		var plant_id: String = candidatos[index]
		var col := index % 5
		var row := int(index / 5)
		var slot := Vector2(start_x + col * slot_w, start_y + row * slot_h)
		var card := Button.new()
		card.position = slot + Vector2(17, 5)
		card.size = Vector2(145, 85)
		card.pivot_offset = card.size / 2.0
		card.text = ""
		card.add_theme_stylebox_override("normal", _style_card(Color("fff0a8"), Color("70400d")))
		card.add_theme_stylebox_override("hover", _style_card(Color("fff7c7"), Color("70400d")))
		card.add_theme_stylebox_override("pressed", _style_card(Color("e7d58b"), Color("70400d")))
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.add_child(card)
		var data: Dictionary = Catalog.plant_data(plant_id)
		var icon := TextureRect.new()
		icon.texture = load(data.get("sprite", "")) as Texture2D
		icon.position = Vector2(8, 5)
		icon.size = Vector2(54, 66)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon)
		var label := Label.new()
		label.text = data.get("name", plant_id) + "\n" + str(data.get("cost", 0))
		label.position = Vector2(68, 5)
		label.size = Vector2(70, 74)
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", Color("493016"))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(label)
		card.pressed.connect(_alternar_planta_baralho.bind(plant_id, card))
	criar_rotulo(panel, "Selecionadas: 0/7", Vector2(35, 530), Vector2(260, 30), 18, Color("fff0c8"))
	var start_button := criar_botao(panel, "Iniciar", Vector2(770, 520), Vector2(190, 43), _confirmar_baralho, 19, Color("3f7843"))
	start_button.name = "StartDeckButton"
	start_button.visible = false
	_atualizar_estado_selecao()

func _style_card(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 3
	style.corner_radius_top_left = 7
	style.corner_radius_top_right = 7
	style.corner_radius_bottom_left = 7
	style.corner_radius_bottom_right = 7
	return style

func _alternar_planta_baralho(plant_id: String, card: Button) -> void:
	if selecao_baralho.has(plant_id):
		selecao_baralho.erase(plant_id)
		card.rotation_degrees = 0
		card.modulate = Color.WHITE
	elif selecao_baralho.size() < 7:
		selecao_baralho.append(plant_id)
		card.rotation_degrees = 90
		card.modulate = Color(1.05, 1.05, 0.82, 1)
	_atualizar_estado_selecao()

func _atualizar_estado_selecao() -> void:
	if not is_instance_valid(deck_overlay):
		return
	# Atualiza o rótulo pelo texto específico para não depender de posição no nó.
	for child in deck_overlay.find_children("*", "Label", true, false):
		var current := child as Label
		if current and current.text.begins_with("Selecionadas:"):
			current.text = "Selecionadas: " + str(selecao_baralho.size()) + "/7"
	var start := deck_overlay.find_child("StartDeckButton", true, false) as Button
	if start:
		start.visible = selecao_baralho.size() == 7

func _confirmar_baralho() -> void:
	if selecao_baralho.size() != 7:
		return
	baralho = selecao_baralho.duplicate()
	if is_instance_valid(deck_overlay):
		deck_overlay.queue_free()
	_iniciar_tabuleiro()

func _iniciar_tabuleiro() -> void:
	restante_inimigos = nivel.get("enemies", {}).duplicate(true)
	total_restante = 0
	for count in restante_inimigos.values():
		total_restante += int(count)
	primeiro_spawn_liberado = false
	tempo_jogo = 0.0
	pontos_folhas = STARTING_CURRENCY
	gerarTabuleiro()
	_construir_hud()
	modo = "contagem"
	tempo_contagem = 3.0
	countdown_overlay = Control.new()
	countdown_overlay.z_index = UI_OVERLAY_Z_INDEX
	countdown_overlay.z_as_relative = false
	countdown_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(countdown_overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.03, 0.02, 0.64)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	countdown_overlay.add_child(shade)
	var label := Label.new()
	label.name = "CountdownLabel"
	label.text = "3"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 86)
	label.add_theme_color_override("font_color", Color("fff6d8"))
	countdown_overlay.add_child(label)

func _construir_nevoeiro_decorativo() -> void:
	if int(nivel.get("fog", 0)) <= 0:
		return

	var viewport_width := get_viewport_rect().size.x
	var extension_width := maxf(0.0, viewport_width - board_origin.x - board_size.x)
	if extension_width <= 0.0:
		return

	var texture := load("res://assets/ui/fog_tile.png") as Texture2D
	if texture == null:
		push_warning("Não foi possível carregar a textura do nevoeiro decorativo.")
		return

	var extension := Control.new()
	extension.name = "FogDecorativeExtension"
	extension.position = Vector2(board_size.x, 0.0)
	extension.size = Vector2(extension_width, board_size.y)
	extension.z_index = FOG_DECORATION_Z_INDEX
	extension.z_as_relative = false
	extension.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extension.clip_contents = true
	board_root.add_child(extension)

	# Repete a mesma textura em blocos do tamanho das células, preenchendo
	# todas as linhas e a faixa entre a borda do tabuleiro e o fim da janela.
	var tile_columns := int(ceil(extension_width / cell_size.x))
	for row in range(linhas):
		for col in range(tile_columns):
			var tile_x := float(col) * cell_size.x
			var tile_width := minf(cell_size.x, extension_width - tile_x)
			if tile_width <= 0.0:
				continue

			var fog_tile := TextureRect.new()
			fog_tile.texture = texture
			fog_tile.position = Vector2(tile_x, float(row) * cell_size.y)
			fog_tile.size = Vector2(tile_width, cell_size.y)
			fog_tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fog_tile.stretch_mode = TextureRect.STRETCH_SCALE
			fog_tile.modulate = Color(0.55, 0.61, 0.57, 0.78)
			fog_tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			extension.add_child(fog_tile)

func gerarTabuleiro() -> void:
	# Cria matriz de Quadrados. Cada elemento mantém uma lista de plantas para permitir
	# futuramente estruturas sobrepostas (por exemplo, vitória-régia + planta terrestre).
	tabuleiro.clear()
	board_root = Control.new()
	board_root.position = board_origin
	board_root.size = board_size
	add_child(board_root)

	# Nos níveis com nevoeiro, uma faixa decorativa prolonga a névoa para além
	# da borda direita do tabuleiro. Ela fica acima dos inimigos que ainda chegam
	# pela margem, mas abaixo do nevoeiro das células e de toda a interface.
	# Por não pertencer à matriz de células, nunca é afetada pela Brisinha.
	_construir_nevoeiro_decorativo()

	# O nevoeiro das células é uma camada independente, acima de plantas,
	# projéteis e inimigos. Os TextureRects individuais permanecem associados
	# às células para a Brisinha poder dissipá-los gradualmente.
	fog_layer = Control.new()
	fog_layer.name = "FogOverlay"
	fog_layer.position = Vector2.ZERO
	fog_layer.size = board_size
	fog_layer.z_index = FOG_OVERLAY_Z_INDEX
	fog_layer.z_as_relative = false
	fog_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_root.add_child(fog_layer)

	var linhas_agua: Array = nivel.get("water_rows", [])
	for r in range(linhas):
		var linha: Array = []
		var aquatica := linhas_agua.has(r + 1)
		for c in range(colunas):
			var seco := false
			if not aquatica and int(nivel.get("dry", 0)) > 0:
				seco = randf() * 100.0 < float(nivel["dry"])
			var nevoeiro := int(nivel.get("fog", 0)) > 0 and c >= colunas - int(nivel["fog"])
			var square := {"row":r, "col":c, "type":2 if aquatica else (3 if seco else 1), "plants":[], "fog":nevoeiro, "fog_node":null, "dry_node":null}
			# Não desenhamos preenchimento nem contorno por célula: o fundo do bioma
			# deve permanecer totalmente visível, e a grade existe apenas para cliques.
			if seco:
				var dry := TextureRect.new()
				dry.texture = load("res://assets/ui/dry_tile.png") as Texture2D
				dry.position = Vector2(c * cell_size.x, r * cell_size.y)
				dry.size = cell_size
				dry.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				dry.stretch_mode = TextureRect.STRETCH_SCALE
				dry.mouse_filter = Control.MOUSE_FILTER_IGNORE
				board_root.add_child(dry)
				square["dry_node"] = dry
			if nevoeiro:
				var fog := TextureRect.new()
				fog.texture = load("res://assets/ui/fog_tile.png") as Texture2D
				fog.position = Vector2(c * cell_size.x, r * cell_size.y)
				fog.size = cell_size
				fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				fog.stretch_mode = TextureRect.STRETCH_SCALE
				fog.modulate = Color(0.55, 0.61, 0.57, 0.78)
				fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
				fog_layer.add_child(fog)
				square["fog_node"] = fog
			var cell_button := Button.new()
			cell_button.position = Vector2(c * cell_size.x, r * cell_size.y)
			cell_button.size = cell_size
			cell_button.text = ""
			cell_button.focus_mode = Control.FOCUS_NONE
			cell_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			# Botões invisíveis: mantêm a área clicável sem desenhar preenchimento,
			# contorno ou realce de hover/pressionamento sobre a arte do bioma.
			cell_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
			cell_button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
			cell_button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
			cell_button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
			cell_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			cell_button.pressed.connect(_on_cell_pressed.bind(r, c))
			board_root.add_child(cell_button)
			linha.append(square)
		tabuleiro.append(linha)

	preview = TextureRect.new()
	preview.size = Vector2(cell_size.x * 0.88, cell_size.y * 0.88)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.modulate = Color(1, 1, 1, 0.43)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.visible = false
	board_root.add_child(preview)

func _construir_hud() -> void:
	cartas_hud.clear()

	# Contador circular: o número fica sobre o próprio ícone, como no mockup.
	var icone_folhas := criar_textura(self, "res://assets/ui/leaf_counter.png", Vector2.ZERO, Vector2(52, 52))
	icone_folhas.name = "LeafCounterIcon"
	icone_folhas.z_index = UI_OVERLAY_Z_INDEX
	icone_folhas.z_as_relative = false
	contador_folhas = criar_rotulo(self, str(pontos_folhas), Vector2(0, 1), Vector2(52, 49), 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	contador_folhas.z_index = UI_OVERLAY_Z_INDEX
	contador_folhas.z_as_relative = false
	contador_folhas.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	contador_folhas.add_theme_color_override("font_shadow_color", Color(0.05, 0.25, 0.08, 0.85))
	contador_folhas.add_theme_constant_override("shadow_offset_x", 1)
	contador_folhas.add_theme_constant_override("shadow_offset_y", 1)

	# Cartas compactas à direita do contador; os sprites são ajustados e centralizados.
	for index in range(baralho.size()):
		var plant_id: String = baralho[index]
		var data: Dictionary = Catalog.plant_data(plant_id)
		var card := Control.new()
		card.name = "Card_" + plant_id
		card.position = Vector2(53 + index * 40, 0)
		card.size = Vector2(36, 60)
		card.z_index = UI_OVERLAY_Z_INDEX
		card.z_as_relative = false
		# A carta funciona como limite externo; a área da ilustração termina
		# antes da faixa inferior reservada ao custo.
		card.clip_contents = true
		add_child(card)

		var bg := criar_textura(card, "res://assets/ui/empty_card.png", Vector2.ZERO, Vector2(36, 60), TextureRect.STRETCH_SCALE)
		bg.modulate = Color.WHITE

		# Caixa de ilustração independente. O Sprite2D é centralizado de verdade
		# e escalado pelo tamanho nativo do PNG para caber somente na área superior.
		var icon_box := Control.new()
		icon_box.name = "PlantIconBox"
		icon_box.position = Vector2(1, 1)
		icon_box.size = Vector2(34, 37)
		icon_box.clip_contents = true
		icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon_box)

		var icon_texture := load(data.get("sprite", "")) as Texture2D
		if icon_texture != null:
			var icon := Sprite2D.new()
			icon.name = "PlantIcon"
			icon.texture = icon_texture
			icon.centered = true
			icon.position = icon_box.size / 2.0
			var texture_size: Vector2 = icon_texture.get_size()
			var available_size: Vector2 = icon_box.size - Vector2(2, 2)
			var fit_scale: float = min(available_size.x / max(1.0, texture_size.x), available_size.y / max(1.0, texture_size.y))
			icon.scale = Vector2.ONE * fit_scale
			icon_box.add_child(icon)

		var cost_label := criar_rotulo(card, str(data.get("cost", 0)), Vector2(0, 40), Vector2(36, 18), 12, Color("3e2b16"), HORIZONTAL_ALIGNMENT_CENTER)
		cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var hit := Button.new()
		hit.position = Vector2.ZERO
		hit.size = Vector2(36, 60)
		hit.text = ""
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		hit.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		hit.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		hit.pressed.connect(_selecionar_carta.bind(plant_id))
		card.add_child(hit)

		var shade := ColorRect.new()
		shade.color = Color(0.06, 0.06, 0.05, 0.69)
		shade.position = Vector2.ZERO
		shade.size = Vector2(36, 0)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(shade)
		cartas_hud.append({"id":plant_id, "panel":card, "button":hit, "shade":shade, "cooldown":0.0, "total":float(data.get("cooldown", 7.0))})

func _selecionar_carta(plant_id: String) -> void:
	if modo != "jogando":
		return
	for card in cartas_hud:
		if card["id"] == plant_id:
			if float(card["cooldown"]) > 0.0:
				return
	var data: Dictionary = Catalog.plant_data(plant_id)
	if pontos_folhas < int(data.get("cost", 0)):
		return
	planta_selecionada = plant_id
	for card in cartas_hud:
		var panel: Control = card["panel"]
		panel.modulate = Color(1.0, 1.0, 0.75, 1.0) if card["id"] == plant_id else Color.WHITE
	_atualizar_preview()

func _on_cell_pressed(row: int, col: int) -> void:
	if modo != "jogando" or row < 0 or col < 0 or row >= linhas or col >= colunas:
		return
	var quadrado: Dictionary = tabuleiro[row][col]
	if planta_selecionada == "":
		return
	if plantar(quadrado):
		planta_selecionada = ""
		for card in cartas_hud:
			var panel: Control = card["panel"]
			panel.modulate = Color.WHITE
		if is_instance_valid(preview):
			preview.visible = false

func plantar(quadrado: Dictionary) -> bool:
	if planta_selecionada == "":
		return false
	if quadrado["plants"].size() > 0:
		return false
	var data: Dictionary = Catalog.plant_data(planta_selecionada)
	var eh_seco := int(quadrado["type"]) == 3
	if eh_seco and planta_selecionada != "gotaAgua":
		return false
	if not eh_seco and planta_selecionada == "gotaAgua":
		return false
	if data.is_empty():
		return false
	var eh_agua := int(quadrado["type"]) == 2
	if eh_agua and not bool(data.get("aquatic", false)):
		return false
	if bool(data.get("aquatic_only", false)) and not eh_agua:
		return false
	var custo := int(data.get("cost", 0))
	if pontos_folhas < custo:
		return false
	pontos_folhas -= custo
	var plant_id := planta_selecionada
	var row := int(quadrado["row"])
	var col := int(quadrado["col"])
	var sprite := TextureRect.new()
	sprite.texture = load(data.get("sprite", "")) as Texture2D
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_root.add_child(sprite)
	var sprite_size := Vector2(cell_size.x * 0.88, cell_size.y * 0.88)
	sprite.position = Vector2(col * cell_size.x + (cell_size.x - sprite_size.x) / 2.0, row * cell_size.y + (cell_size.y - sprite_size.y) / 2.0)
	sprite.size = sprite_size
	var instance := {"id":plant_id, "row":row, "col":col, "x":col * cell_size.x + cell_size.x / 2.0, "y":row * cell_size.y + cell_size.y / 2.0, "hp":int(data.get("hp", 100)), "max_hp":int(data.get("hp", 100)), "node":sprite, "attack_cooldown":0.0, "windup":0.0, "attacking":false, "frame_index":0, "producer_timer":float(data.get("produce_time", 8.0)), "special_cooldown":0.0, "invincible":bool(data.get("invincible", false)), "slow_aura":false, "cleared_fog_cells":[], "transform_state":"normal", "transform_timer":2.0}
	plantas.append(instance)
	quadrado["plants"].append(instance)
	if plant_id == "brisinha":
		_brisinha_dissipar_nevoeiro(instance)
	for card in cartas_hud:
		if card["id"] == plant_id:
			card["cooldown"] = float(card["total"])
			break
	_atualizar_contador_folhas()
	return true

func removerPlanta(planta: Dictionary) -> void:
	if not plantas.has(planta):
		return
	var row := int(planta["row"])
	var col := int(planta["col"])
	if row >= 0 and col >= 0 and row < tabuleiro.size() and col < tabuleiro[row].size():
		var layers: Array = tabuleiro[row][col]["plants"]
		if layers.has(planta):
			# Remove a camada mais recente primeiro, como previsto para futuras plantas sobrepostas.
			layers.erase(planta)
	if planta.get("id", "") == "brisinha":
		_brisinha_restaurar_nevoeiro(planta)
	plantas.erase(planta)
	if is_instance_valid(planta.get("node")):
		planta["node"].queue_free()

func comportamentoPlantas(delta: float) -> void:
	for enemy in inimigos:
		enemy["slow_multiplier"] = 1.0
	for i in range(plantas.size() - 1, -1, -1):
		var plant: Dictionary = plantas[i]
		var data: Dictionary = Catalog.plant_data(plant["id"])
		var kind: String = data.get("kind", "blocker")
		if plant["id"] == "gotaAgua":
			plant["transform_timer"] = float(plant["transform_timer"]) - delta
			if plant["transform_state"] == "normal" and float(plant["transform_timer"]) <= 0.0:
				var gota_action: Array = data.get("action", [])
				if not gota_action.is_empty():
					plant["node"].texture = load(gota_action[0]) as Texture2D
				plant["transform_state"] = "action"
				plant["transform_timer"] = float(data.get("action_duration", 1.0))
			elif plant["transform_state"] == "action" and float(plant["transform_timer"]) <= 0.0:
				var gota_row := int(plant["row"])
				var gota_col := int(plant["col"])
				if gota_row < tabuleiro.size() and gota_col < tabuleiro[gota_row].size():
					var gota_square: Dictionary = tabuleiro[gota_row][gota_col]
					gota_square["type"] = 1
					var dry_node: TextureRect = gota_square.get("dry_node") as TextureRect
					if is_instance_valid(dry_node):
						dry_node.queue_free()
					gota_square["dry_node"] = null
				removerPlanta(plant)
			continue
		plant["attack_cooldown"] = max(0.0, float(plant["attack_cooldown"]) - delta)
		plant["special_cooldown"] = max(0.0, float(plant["special_cooldown"]) - delta)
		if kind == "producer":
			plant["producer_timer"] = float(plant["producer_timer"]) - delta
			if float(plant["producer_timer"]) <= 0.0:
				_criar_folhinha(Vector2(plant["x"], plant["y"] - 18))
				plant["producer_timer"] = float(data.get("produce_time", 8.0))
		elif kind == "shooter" or kind == "shooter_double":
			comportamento_atirador(plant, data, delta)
		elif kind == "roller":
			plant["x"] = float(plant["x"]) + float(data.get("roll_speed", 210.0)) * delta
			plant["node"].position.x = float(plant["x"]) - cell_size.x * 0.44
			for enemy_index in range(inimigos.size() - 1, -1, -1):
				var enemy: Dictionary = inimigos[enemy_index]
				if int(enemy["row"]) == int(plant["row"]) and abs(float(enemy["x"]) - float(plant["x"])) <= 46:
					danificarInimigo(enemy, 999999)
			if float(plant["x"]) > board_size.x + cell_size.x * 0.55:
				removerPlanta(plant)
		elif kind == "slower":
			for enemy in inimigos:
				if int(enemy["row"]) == int(plant["row"]) and abs(float(enemy["x"]) - float(plant["x"])) < 55:
					enemy["slow_multiplier"] = 0.5
		elif kind == "sacrifice":
			var target: Dictionary = {}
			for enemy in inimigos:
				if abs(int(enemy["row"]) - int(plant["row"])) <= 0 and abs(float(enemy["x"]) - float(plant["x"])) <= 46:
					target = enemy
					break
			if not target.is_empty():
				danificarInimigo(target, 999999)
				removerPlanta(plant)
		elif kind == "four_way":
			if float(plant["special_cooldown"]) <= 0.0 and _inimigo_nos_raios(plant, 3):
				for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					_criar_projetil(plant["x"], plant["y"], direction, int(data.get("damage", 40)), data.get("projectile", "res://assets/projectiles/bola_cacto.png"), 220.0, float(data.get("projectile_max_dimension", 5.0)))
				var action_frames: Array = data.get("action", [])
				if action_frames.size() > 0:
					plant["node"].texture = load(action_frames[0]) as Texture2D
				plant["special_cooldown"] = float(data.get("cooldown", 2.0))
			elif float(plant["special_cooldown"]) <= 0.0:
				plant["node"].texture = load(data.get("sprite", "")) as Texture2D
		if kind == "wall" and is_instance_valid(plant.get("node")):
			var ratio = float(plant["hp"]) / max(1.0, float(plant["max_hp"]))
			if ratio <= 0.33:
				plant["node"].texture = load(data.get("degraded2", data.get("sprite", ""))) as Texture2D
			elif ratio <= 0.5:
				plant["node"].texture = load(data.get("degraded1", data.get("sprite", ""))) as Texture2D
			else:
				plant["node"].texture = load(data.get("sprite", "")) as Texture2D

func comportamento_atirador(plant: Dictionary, data: Dictionary, delta: float) -> void:
	# Atiradores só adquirem alvos depois que a caixa visual do inimigo cruza
	# a borda direita do tabuleiro. Inimigos ainda fora da área jogável não
	# iniciam animação nem consomem o tempo de preparação do disparo.
	var tem_alvo := false
	for enemy in inimigos:
		if not _inimigo_adentrou_tabuleiro(enemy):
			continue
		if int(enemy["row"]) == int(plant["row"]) and float(enemy["x"]) > float(plant["x"]):
			tem_alvo = true
			break
	if not tem_alvo:
		plant["attacking"] = false
		plant["windup"] = 0.0
		var idle_data: Dictionary = Catalog.plant_data(plant["id"])
		plant["node"].texture = load(idle_data.get("sprite", "")) as Texture2D
		return
	if not bool(plant["attacking"]) and float(plant["attack_cooldown"]) <= 0.0:
		plant["attacking"] = true
		plant["windup"] = 0.0
		plant["frame_index"] = 0
	if bool(plant["attacking"]):
		plant["windup"] = float(plant["windup"]) + delta
		var action_frames: Array = data.get("action", [])
		var attack_time := float(data.get("attack_time", 0.75))
		if action_frames.size() > 0:
			var frame = min(action_frames.size() - 1, int((float(plant["windup"]) / attack_time) * action_frames.size()))
			plant["node"].texture = load(action_frames[frame]) as Texture2D
		if float(plant["windup"]) >= attack_time:
			var projectile: String = data.get("projectile", "res://assets/projectiles/castanha.png")
			var damage := int(data.get("damage", 25))
			var projectile_max_dimension := float(data.get("projectile_max_dimension", 5.0))
			_criar_projetil(float(plant["x"]) + 13, float(plant["y"]), Vector2.RIGHT, damage, projectile, 270.0, projectile_max_dimension)
			if plant["id"] == "coqueiroMaroto":
				_criar_projetil(float(plant["x"]) + 22, float(plant["y"]), Vector2.RIGHT, damage, projectile, 270.0, projectile_max_dimension)
			plant["attacking"] = false
			plant["windup"] = 0.0
			plant["attack_cooldown"] = float(data.get("cooldown", 2.2))
			plant["node"].texture = load(data.get("sprite", "")) as Texture2D

func _inimigo_adentrou_tabuleiro(enemy: Dictionary) -> bool:
	# Considera o inimigo dentro do tabuleiro quando qualquer parte do seu
	# sprite cruza uma das bordas da área jogável. Como ele vem da direita,
	# isso só acontece quando sua borda esquerda atravessa o limite direito.
	var enemy_x := float(enemy.get("x", -INF))
	var sprite_size: Vector2 = enemy.get("sprite_size", Vector2(cell_size.x * 0.7, cell_size.y * 0.7))
	var half_width := sprite_size.x * 0.5
	var enemy_left := enemy_x - half_width
	var enemy_right := enemy_x + half_width
	return enemy_right > 0.0 and enemy_left < board_size.x

func _inimigo_nos_raios(plant: Dictionary, alcance: int) -> bool:
	for enemy in inimigos:
		if not _inimigo_adentrou_tabuleiro(enemy):
			continue
		var dx: float = float(enemy["x"]) - float(plant["x"])
		var dy: float = float(enemy["y"]) - float(plant["y"])
		if (int(enemy["row"]) == int(plant["row"]) and abs(dx) <= alcance * cell_size.x) or (abs(dx) <= cell_size.x and abs(dy) <= alcance * cell_size.y):
			return true
	return false

func comportamentoInimigos(delta: float) -> void:
	for i in range(inimigos.size() - 1, -1, -1):
		var enemy: Dictionary = inimigos[i]
		var target: Dictionary = {}
		for plant in plantas:
			var plant_data: Dictionary = Catalog.plant_data(plant["id"])
			if int(plant["row"]) != int(enemy["row"]) or plant_data.get("kind", "") == "roller":
				continue
			var distance: float = float(enemy["x"]) - float(plant["x"])
			if distance <= 30.0 and distance >= -28.0:
				target = plant
				break
		if not target.is_empty():
			enemy["x"] = float(target["x"]) + cell_size.x * 0.34
			enemy["attacking"] = true
			enemy["attack_timer"] = float(enemy["attack_timer"]) + delta
			var enemy_data: Dictionary = Catalog.ENEMIES[enemy["type"]]
			if float(enemy["attack_timer"]) >= 1.0:
				danificarPlanta(target, int(enemy_data.get("damage", 20)))
				enemy["attack_timer"] = 0.0
			enemy["node"].modulate = Color(1.0, 0.78, 0.72, 1)
			enemy["node"].texture = load(enemy_data.get("action", enemy_data.get("sprite", ""))) as Texture2D
		else:
			enemy["attacking"] = false
			enemy["attack_timer"] = 0.0
			var enemy_data2: Dictionary = Catalog.ENEMIES[enemy["type"]]
			var speed := float(enemy_data2.get("speed", 15.0)) * float(enemy.get("slow_multiplier", 1.0))
			enemy["x"] = float(enemy["x"]) - speed * delta
			enemy["node"].modulate = Color.WHITE
			enemy["node"].texture = load(enemy_data2.get("sprite", "")) as Texture2D
		# Sprite2D usa a origem no centro; a textura permanece ancorada no centro
		# da caixa visual durante todo o movimento, inclusive ao trocar a animação.
		enemy["node"].position = Vector2(float(enemy["x"]), float(enemy["y"]))
		if float(enemy["x"]) < -cell_size.x * 0.36:
			_acionar_derrota()
			return

func _linhas_elegiveis_inimigo(enemy_type: String) -> Array[int]:
	var enemy_info: Dictionary = Catalog.ENEMIES.get(enemy_type, {})
	var aquatic := bool(enemy_info.get("aquatic", false))
	var linhas_agua: Array = nivel.get("water_rows", [])
	var linhas_candidatas: Array[int] = []
	for row in range(linhas):
		var linha_e_agua := linhas_agua.has(row + 1)
		# Inimigos terrestres não podem surgir na água; os aquáticos podem usar
		# qualquer linha, inclusive as terrestres.
		if not linha_e_agua or aquatic:
			linhas_candidatas.append(row)
	return linhas_candidatas

func _tipos_elegiveis_para_spawn() -> Array[String]:
	var tipos: Array[String] = []
	for enemy_name in restante_inimigos.keys():
		var candidate_type := str(enemy_name)
		if int(restante_inimigos[enemy_name]) <= 0:
			continue
		if not _linhas_elegiveis_inimigo(candidate_type).is_empty():
			tipos.append(candidate_type)
	return tipos

func criarInimigo() -> void:
	# Cada grupo tem de 1 a 3 unidades. O tipo é sorteado individualmente
	# para cada unidade, usando uma bolsa embaralhada para evitar que um grupo
	# inteiro saia sempre com a mesma espécie quando há outras disponíveis.
	# Os limites por espécie continuam respeitando o catálogo da fase.
	if total_restante <= 0:
		return

	var quantidade = min(randi_range(1, 3), total_restante)
	var bolsa_tipos: Array[String] = []
	var linhas_usadas_por_tipo: Dictionary = {}

	for _index in range(quantidade):
		var tipos_elegiveis := _tipos_elegiveis_para_spawn()
		if tipos_elegiveis.is_empty():
			break

		# Remove da bolsa tipos que acabaram de atingir sua cota nesta fase.
		for bag_index in range(bolsa_tipos.size() - 1, -1, -1):
			if not tipos_elegiveis.has(bolsa_tipos[bag_index]):
				bolsa_tipos.remove_at(bag_index)

		# A bolsa contém cada tipo elegível uma vez. Só volta a sortear tipos
		# já usados depois de passar pelos demais tipos ainda disponíveis.
		if bolsa_tipos.is_empty():
			bolsa_tipos = tipos_elegiveis.duplicate()
			bolsa_tipos.shuffle()

		var enemy_type: String = bolsa_tipos.pop_front()
		var linhas_disponiveis := _linhas_elegiveis_inimigo(enemy_type)
		var linhas_usadas: Array = linhas_usadas_por_tipo.get(enemy_type, [])
		var linhas_novas: Array[int] = []
		for row_value in linhas_disponiveis:
			var row_candidate := int(row_value)
			if not linhas_usadas.has(row_candidate):
				linhas_novas.append(row_candidate)
		if linhas_novas.is_empty():
			linhas_usadas.clear()
			for row_value in linhas_disponiveis:
				linhas_novas.append(int(row_value))
		var row_selected: int = int(linhas_novas.pick_random())
		linhas_usadas.append(row_selected)
		linhas_usadas_por_tipo[enemy_type] = linhas_usadas

		if not _criar_inimigo_individual(enemy_type, row_selected):
			continue

		restante_inimigos[enemy_type] = int(restante_inimigos[enemy_type]) - 1
		total_restante = max(0, total_restante - 1)

func _criar_inimigo_individual(enemy_type: String, row_selected: int) -> bool:
	var enemy_data: Dictionary = Catalog.ENEMIES[enemy_type]
	var enemy_texture := load(enemy_data.get("sprite", "")) as Texture2D
	if enemy_texture == null:
		push_warning("Não foi possível carregar a textura do inimigo: " + enemy_type)
		return false

	# Sprite2D centralizado: a escala parte do tamanho real do PNG e é estável
	# também quando a animação muda para a textura de ação.
	var enemy_box_size := Vector2(cell_size.x * 0.72, cell_size.y * 0.76) * 1.5
	var texture_size := enemy_texture.get_size()
	var scale_factor = min(enemy_box_size.x / texture_size.x, enemy_box_size.y / texture_size.y)
	var visible_size = texture_size * scale_factor
	# O inimigo nasce completamente fora da borda direita da janela. A posição
	# usa coordenadas locais de board_root; o vão entre a tela e o tabuleiro é
	# percorrido visivelmente antes de a ameaça alcançar a área jogável.
	var viewport_right_local := get_viewport_rect().size.x - board_origin.x
	var x = viewport_right_local + visible_size.x * 0.5 + 6.0

	# Se já houver outro inimigo na mesma linha ainda à direita, posiciona o
	# novo atrás dele, mantendo uma separação e evitando que apareçam fundidos.
	for existing_enemy in inimigos:
		if int(existing_enemy["row"]) != row_selected:
			continue
		var existing_size: Vector2 = existing_enemy.get("sprite_size", visible_size)
		var existing_right_edge := float(existing_enemy["x"]) + existing_size.x * 0.5
		x = max(x, existing_right_edge + visible_size.x * 0.5 + cell_size.x * 0.12)
	var y := row_selected * cell_size.y + cell_size.y / 2.0
	var sprite := Sprite2D.new()
	sprite.texture = enemy_texture
	sprite.centered = true
	sprite.position = Vector2(x, y)
	sprite.scale = Vector2.ONE * scale_factor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	board_root.add_child(sprite)
	inimigos.append({"type":enemy_type, "row":row_selected, "x":x, "y":y, "hp":int(enemy_data.get("hp", 100)), "max_hp":int(enemy_data.get("hp", 100)), "node":sprite, "sprite_size":visible_size, "attacking":false, "attack_timer":0.0, "slow_multiplier":1.0})
	return true

func removerInimigo(inimigo: Dictionary) -> void:
	if not inimigos.has(inimigo):
		return
	inimigos.erase(inimigo)
	if is_instance_valid(inimigo.get("node")):
		inimigo["node"].queue_free()
	# A morte de qualquer inimigo chama imediatamente o próximo grupo, sem timer.
	if primeiro_spawn_liberado and total_restante > 0 and not game_over:
		criarInimigo()

func danificarInimigo(inimigo: Dictionary, dano: int) -> void:
	if not inimigos.has(inimigo):
		return
	inimigo["hp"] = int(inimigo["hp"]) - dano
	if int(inimigo["hp"]) <= 0:
		removerInimigo(inimigo)

func danificarPlanta(planta: Dictionary, dano: int) -> void:
	if bool(planta.get("invincible", false)) or not plantas.has(planta):
		return
	planta["hp"] = int(planta["hp"]) - dano
	if int(planta["hp"]) <= 0:
		removerPlanta(planta)

func _criar_projetil(x: float, y: float, direcao: Vector2, dano: int, textura_path: String, velocidade: float, max_render_dimension: float) -> void:
	var texture := load(textura_path) as Texture2D
	if texture == null:
		push_warning("Não foi possível carregar o projétil: " + textura_path)
		return
	var texture_size := texture.get_size()
	var render_limit = max(0.1, max_render_dimension)
	var scale_factor = render_limit / max(texture_size.x, texture_size.y)
	var visible_size = texture_size * scale_factor
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = true
	sprite.position = Vector2(x, y)
	sprite.scale = Vector2.ONE * scale_factor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board_root.add_child(sprite)
	var pos := Vector2(x, y)
	projeteis.append({"node":sprite, "pos":pos, "direction":direcao.normalized(), "damage":dano, "speed":velocidade})

func _atualizar_projeteis(delta: float) -> void:
	for i in range(projeteis.size() - 1, -1, -1):
		var shot: Dictionary = projeteis[i]
		shot["pos"] = shot["pos"] + shot["direction"] * float(shot["speed"]) * delta
		var pos: Vector2 = shot["pos"]
		shot["node"].position = pos
		var hit_enemy: Dictionary = {}
		for enemy in inimigos:
			# A área de acerto acompanha a caixa reduzida e centralizada do sprite.
			var enemy_size: Vector2 = enemy.get("sprite_size", Vector2(cell_size.x * 0.7, cell_size.y * 0.7))
			var half_hitbox := enemy_size * 0.42
			if abs(float(enemy["x"]) - pos.x) <= half_hitbox.x and abs(float(enemy["y"]) - pos.y) <= half_hitbox.y:
				hit_enemy = enemy
				break
		if not hit_enemy.is_empty():
			danificarInimigo(hit_enemy, int(shot["damage"]))
			_remover_projetil(shot)
			continue
		if abs(pos.x) > board_size.x + cell_size.x * 0.45 or abs(pos.y) > board_size.y + cell_size.y * 0.45 or pos.x < -cell_size.x * 0.45 or pos.y < -cell_size.y * 0.45:
			_remover_projetil(shot)
			continue

func _remover_projetil(shot: Dictionary) -> void:
	if projeteis.has(shot):
		projeteis.erase(shot)
	if is_instance_valid(shot.get("node")):
		shot["node"].queue_free()

func _brisinha_dissipar_nevoeiro(planta: Dictionary) -> void:
	var row := int(planta["row"])
	var start_col := int(planta["col"])
	var cols_cobertas: Array[Vector2i] = []
	for offset in range(1, 4):
		var col := start_col + offset
		if row >= tabuleiro.size() or col >= colunas:
			return
		var square: Dictionary = tabuleiro[row][col]
		if not bool(square.get("fog", false)):
			return
		cols_cobertas.append(Vector2i(row, col))
	# A Brisinha precisa encontrar três células enevoadas consecutivas à frente.
	# A dissipação é gradual e só termina após 1,25 s de atuação contínua.
	planta["cleared_fog_cells"] = cols_cobertas
	planta["fog_progress"] = 0.0

func _atualizar_brisinhas(delta: float) -> void:
	for planta in plantas:
		if planta.get("id", "") != "brisinha":
			continue
		var cells: Array = planta.get("cleared_fog_cells", [])
		if cells.size() != 3:
			continue
		var progress = min(1.0, float(planta.get("fog_progress", 0.0)) + delta / BRISINHA_DISSIPATION_SECONDS)
		planta["fog_progress"] = progress
		for cell in cells:
			if cell.x >= tabuleiro.size() or cell.y >= tabuleiro[cell.x].size():
				continue
			var fog_node: TextureRect = tabuleiro[cell.x][cell.y].get("fog_node") as TextureRect
			if is_instance_valid(fog_node):
				fog_node.visible = progress < 1.0
				fog_node.modulate = Color(0.55, 0.61, 0.57, 0.78 * (1.0 - progress))

func _brisinha_restaurar_nevoeiro(planta: Dictionary) -> void:
	for cell in planta.get("cleared_fog_cells", []):
		var outro_dissipador := false
		for outra in plantas:
			if outra == planta or outra.get("id", "") != "brisinha":
				continue
			if outra.get("cleared_fog_cells", []).has(cell):
				outro_dissipador = true
				break
		if not outro_dissipador and cell.x < tabuleiro.size() and cell.y < tabuleiro[cell.x].size():
			var fog_node: TextureRect = tabuleiro[cell.x][cell.y].get("fog_node") as TextureRect
			if is_instance_valid(fog_node):
				fog_node.visible = true
				fog_node.modulate = Color(0.55, 0.61, 0.57, 0.78)

func _criar_folhinha(pos: Vector2) -> void:
	var pickup := TextureButton.new()
	pickup.texture_normal = load("res://assets/ui/leaf_pickup.png") as Texture2D
	pickup.texture_hover = pickup.texture_normal
	pickup.ignore_texture_size = true
	pickup.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pickup.position = pos - Vector2(13, 13)
	pickup.size = Vector2(26, 26)
	pickup.tooltip_text = "+25 folhas"
	pickup.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pickup.pressed.connect(_coletar_folhinha.bind(pickup))
	board_root.add_child(pickup)
	folhinhas.append(pickup)

func _coletar_folhinha(pickup: TextureButton) -> void:
	if not is_instance_valid(pickup) or not folhinhas.has(pickup):
		return
	pontos_folhas += 25
	folhinhas.erase(pickup)
	pickup.queue_free()
	_atualizar_contador_folhas()

func _atualizar_folhinhas(delta: float) -> void:
	tempo_folhinha -= delta
	if tempo_folhinha <= 0.0:
		var x := randf_range(cell_size.x * 0.30, board_size.x - cell_size.x * 0.30)
		var y := randf_range(cell_size.y * 0.30, board_size.y - cell_size.y * 0.30)
		_criar_folhinha(Vector2(x, y))
		tempo_folhinha = randf_range(9.0, 13.0)

func _atualizar_cooldowns(delta: float) -> void:
	for card in cartas_hud:
		if float(card["cooldown"]) > 0.0:
			card["cooldown"] = max(0.0, float(card["cooldown"]) - delta)
		var shade: ColorRect = card["shade"]
		var total: float = max(0.1, float(card["total"]))
		var ratio: float = float(card["cooldown"]) / total
		shade.visible = ratio > 0.0
		shade.size = Vector2(36, 60.0 * ratio)

func _atualizar_contador_folhas() -> void:
	if is_instance_valid(contador_folhas):
		contador_folhas.text = str(pontos_folhas)

func _atualizar_preview() -> void:
	if not is_instance_valid(preview) or not is_instance_valid(board_root):
		return
	if planta_selecionada == "" or modo != "jogando":
		preview.visible = false
		return
	var mouse := get_global_mouse_position()
	var rect := Rect2(board_origin, board_size)
	if not rect.has_point(mouse):
		preview.visible = false
		return
	var col = clamp(int((mouse.x - board_origin.x) / cell_size.x), 0, colunas - 1)
	var row = clamp(int((mouse.y - board_origin.y) / cell_size.y), 0, linhas - 1)
	var square: Dictionary = tabuleiro[row][col]
	var data: Dictionary = Catalog.plant_data(planta_selecionada)
	var is_dry := int(square["type"]) == 3
	var is_gota := planta_selecionada == "gotaAgua"
	var valid = square["plants"].is_empty() and ((is_dry and is_gota) or (not is_dry and not is_gota))
	if int(square["type"]) == 2 and not bool(data.get("aquatic", false)):
		valid = false
	if bool(data.get("aquatic_only", false)) and int(square["type"]) != 2:
		valid = false
	if pontos_folhas < int(data.get("cost", 0)):
		valid = false
	preview.texture = load(data.get("sprite", "")) as Texture2D
	preview.position = Vector2(col * cell_size.x + (cell_size.x - preview.size.x) / 2.0, row * cell_size.y + (cell_size.y - preview.size.y) / 2.0)
	preview.modulate = Color(0.75, 1.0, 0.65, 0.48) if valid else Color(1.0, 0.32, 0.25, 0.48)
	preview.visible = true

func _verificar_vitoria() -> void:
	if total_restante <= 0 and inimigos.is_empty() and not game_over:
		var still_pending := false
		for count in restante_inimigos.values():
			if int(count) > 0:
				still_pending = true
				break
		if not still_pending:
			_acionar_vitoria()

func _acionar_vitoria() -> void:
	if game_over:
		return
	game_over = true
	modo = "vitoria"
	var rewards: Array = GameState.concluir_nivel(GameState.current_level_id)
	_mostrar_resultado_vitoria(rewards)

func _acionar_derrota() -> void:
	if game_over:
		return
	game_over = true
	GameState.perder_nivel()
	get_tree().change_scene_to_file("res://scenes/world_map.tscn")

func _mostrar_resultado_vitoria(rewards: Array) -> void:
	result_overlay = Control.new()
	result_overlay.z_index = UI_OVERLAY_Z_INDEX
	result_overlay.z_as_relative = false
	result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(result_overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.03, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_overlay.add_child(shade)
	var panel := criar_painel(result_overlay, Vector2(195, 125), Vector2(762, 405), Color("fff6df"), 16, Color("6c8258"))
	criar_rotulo(panel, "VITÓRIA!", Vector2(30, 17), Vector2(702, 48), 34, Color("376d3f"), HORIZONTAL_ALIGNMENT_CENTER)
	criar_rotulo(panel, nivel["region"] + " — Fase " + nivel["name"], Vector2(30, 68), Vector2(330, 48), 20, INK, HORIZONTAL_ALIGNMENT_CENTER)
	criar_rotulo(panel, "+" + str(nivel["points"]) + " pontos", Vector2(30, 124), Vector2(330, 42), 26, Color("a9571d"), HORIZONTAL_ALIGNMENT_CENTER)
	criar_rotulo(panel, "Total: " + str(GameState.total_points), Vector2(30, 172), Vector2(330, 30), 17, INK, HORIZONTAL_ALIGNMENT_CENTER)
	var divider := ColorRect.new()
	divider.position = Vector2(380, 83)
	divider.size = Vector2(2, 215)
	divider.color = Color("b6c3a7")
	panel.add_child(divider)
	criar_rotulo(panel, "DESBLOQUEADO", Vector2(405, 76), Vector2(320, 35), 19, Color("376d3f"), HORIZONTAL_ALIGNMENT_CENTER)
	if rewards.is_empty():
		criar_rotulo(panel, "Nenhum novo item nesta fase.", Vector2(405, 145), Vector2(320, 80), 16, Color("59675b"), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		for index in range(rewards.size()):
			var reward: Dictionary = rewards[index]
			if reward.get("type", "") == "plant":
				var data: Dictionary = Catalog.plant_data(reward["id"])
				criar_textura(panel, data.get("sprite", ""), Vector2(430, 118 + index * 75), Vector2(52, 52))
				criar_rotulo(panel, data.get("name", reward["id"]), Vector2(492, 124 + index * 75), Vector2(225, 40), 16, INK)
			else:
				var unlocked: Dictionary = Catalog.level_data(reward["id"])
				criar_textura(panel, "res://assets/ui/marker_available.png", Vector2(440, 123 + index * 54), Vector2(28, 28))
				criar_rotulo(panel, unlocked.get("region", "") + " — " + unlocked.get("name", "Fase"), Vector2(480, 120 + index * 54), Vector2(240, 34), 14, INK)
	criar_botao(panel, "Ir ao mapa", Vector2(275, 330), Vector2(210, 48), _ir_ao_mapa, 19)

func _ir_ao_mapa() -> void:
	get_tree().change_scene_to_file("res://scenes/world_map.tscn")
