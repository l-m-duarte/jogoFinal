extends "res://scripts/screen_base.gd"

## Tela inicial minimalista. A escolha da região acontece somente aqui.
## A campanha não retorna a esta tela depois de iniciada.

func _ready() -> void:
	criar_fundo(Color.BLACK)
	_construir_tela()

func _construir_tela() -> void:
	var titulo := criar_rotulo(
		self,
		"Selecione uma região",
		Vector2(250, 118),
		Vector2(652, 32),
		20,
		Color.WHITE,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))

	# Sublinhado simples, como na referência enviada.
	var sublinhado := ColorRect.new()
	sublinhado.position = Vector2(464, 151)
	sublinhado.size = Vector2(224, 2)
	sublinhado.color = Color.WHITE
	sublinhado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sublinhado)

	var regioes := ["Centro-Oeste", "Norte", "Nordeste", "Sul", "Sudeste"]
	var inicio_y := 188.0
	for indice in range(regioes.size()):
		var nome: String = regioes[indice]
		var botao := Button.new()
		botao.text = nome
		botao.position = Vector2(426, inicio_y + indice * 48.0)
		botao.size = Vector2(300, 32)
		botao.flat = true
		botao.focus_mode = Control.FOCUS_NONE
		botao.add_theme_font_size_override("font_size", 20)
		botao.add_theme_color_override("font_color", Color.WHITE)
		botao.add_theme_color_override("font_hover_color", Color("d8d8d8"))
		botao.add_theme_color_override("font_pressed_color", Color("aaaaaa"))
		botao.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		botao.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		botao.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		botao.pressed.connect(_selecionar_regiao.bind(nome))
		add_child(botao)

func _selecionar_regiao(region_name: String) -> void:
	if GameState.campaign_started:
		return
	GameState.iniciar_campanha(region_name)
	GameState.dispensar_derrota()
	get_tree().change_scene_to_file("res://scenes/world_map.tscn")
