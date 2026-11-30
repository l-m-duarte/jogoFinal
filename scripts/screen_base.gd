class_name ScreenBase
extends Control

const BG_COLOR := Color("dceff0")
const INK := Color("203b37")
const ORANGE := Color("9b4e17")
const GREEN := Color("477a45")

func criar_fundo(cor: Color = BG_COLOR) -> void:
    var bg := ColorRect.new()
    bg.color = cor
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bg)
    move_child(bg, 0)

func criar_rotulo(parent: Node, texto: String, pos: Vector2, tamanho: Vector2, fonte: int = 22, cor: Color = INK, alinhamento: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
    var label := Label.new()
    label.text = texto
    label.position = pos
    label.size = tamanho
    label.add_theme_font_size_override("font_size", fonte)
    label.add_theme_color_override("font_color", cor)
    label.horizontal_alignment = alinhamento
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(label)
    return label

func criar_painel(parent: Node, pos: Vector2, tamanho: Vector2, cor: Color = Color("fff8e7"), raio: int = 14, borda: Color = Color("6b7f69")) -> Panel:
    var panel := Panel.new()
    panel.position = pos
    panel.size = tamanho
    var style := StyleBoxFlat.new()
    style.bg_color = cor
    style.corner_radius_top_left = raio
    style.corner_radius_top_right = raio
    style.corner_radius_bottom_left = raio
    style.corner_radius_bottom_right = raio
    style.border_width_left = 2
    style.border_width_right = 2
    style.border_width_top = 2
    style.border_width_bottom = 2
    style.border_color = borda
    style.shadow_color = Color(0, 0, 0, 0.16)
    style.shadow_size = 5
    panel.add_theme_stylebox_override("panel", style)
    parent.add_child(panel)
    return panel

func criar_botao(parent: Node, texto: String, pos: Vector2, tamanho: Vector2, callback: Callable, fonte: int = 19, cor: Color = Color("3e7046")) -> Button:
    var btn := Button.new()
    btn.text = texto
    btn.position = pos
    btn.size = tamanho
    btn.add_theme_font_size_override("font_size", fonte)
    btn.add_theme_color_override("font_color", Color("fffbed"))
    btn.add_theme_color_override("font_hover_color", Color("ffffff"))
    btn.add_theme_color_override("font_pressed_color", Color("fffbed"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = cor
    normal.corner_radius_top_left = 9
    normal.corner_radius_top_right = 9
    normal.corner_radius_bottom_left = 9
    normal.corner_radius_bottom_right = 9
    normal.border_width_bottom = 4
    normal.border_color = cor.darkened(0.25)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = cor.lightened(0.12)
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = cor.darkened(0.1)
    btn.add_theme_stylebox_override("normal", normal)
    btn.add_theme_stylebox_override("hover", hover)
    btn.add_theme_stylebox_override("pressed", pressed)
    btn.add_theme_stylebox_override("disabled", normal)
    btn.pressed.connect(callback)
    parent.add_child(btn)
    return btn

func criar_textura(parent: Node, caminho: String, pos: Vector2, tamanho: Vector2, stretch: int = TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
    var rect := TextureRect.new()
    rect.texture = load(caminho) as Texture2D
    rect.position = pos
    rect.size = tamanho
    rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    rect.stretch_mode = stretch
    rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(rect)
    return rect

func aplicar_material_cinza(target: CanvasItem) -> void:
    var shader := Shader.new()
    shader.code = "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV) * COLOR; float l = dot(c.rgb, vec3(0.299, 0.587, 0.114)); COLOR = vec4(vec3(l), c.a); }"
    var material := ShaderMaterial.new()
    material.shader = shader
    target.material = material
