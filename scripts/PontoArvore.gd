class_name PontoArvore
extends Button
## Ponto de plantio de árvore nativa. Vazio mostra uma cova com muda; plantado, a árvore
## da espécie balançando ao vento (o ipê solta pétalas). Seleção com anel pulsante no chão.

static var _shader_vento: Shader

var ponto := 0

var _icone: TextureRect
var _rotulo: Label
var _petalas: CPUParticles2D
var _estava_plantada := false
var _plantio_pendente := false
var _ja_aplicado := false
var _plantada := false
var _selecionado := false
var _tempo := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(92, 92)
	clip_contents = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	var vazio := StyleBoxEmpty.new()
	for nome in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(nome, vazio)

	if _shader_vento == null:
		_shader_vento = load("res://assets/shaders/balanco_vento.gdshader") as Shader
	var material_vento := ShaderMaterial.new()
	material_vento.shader = _shader_vento
	material_vento.set_shader_parameter("fase", ponto * 1.7)
	material_vento.set_shader_parameter("amplitude", 0.0 if Preferencias.reduzir_movimento() else 2.5)

	_icone = TextureRect.new()
	_icone.name = "Icone"
	_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icone.anchor_right = 1
	_icone.anchor_bottom = 1
	_icone.offset_left = -2
	_icone.offset_top = -14
	_icone.offset_right = 2
	_icone.offset_bottom = -14
	_icone.material = material_vento
	add_child(_icone)

	_rotulo = Label.new()
	_rotulo.name = "Rotulo"
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo.anchor_top = 1
	_rotulo.anchor_right = 1
	_rotulo.anchor_bottom = 1
	_rotulo.offset_left = -8
	_rotulo.offset_top = -18
	_rotulo.offset_right = 8
	_rotulo.offset_bottom = 2
	_rotulo.add_theme_font_size_override("font_size", 12)
	_rotulo.add_theme_constant_override("outline_size", 4)
	_rotulo.add_theme_color_override("font_outline_color", Color(0.06, 0.09, 0.04, 0.95))
	add_child(_rotulo)

	mouse_entered.connect(_ao_entrar_mouse)
	mouse_exited.connect(_escalar.bind(1.0))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _ao_entrar_mouse() -> void:
	AudioManager.tocar_sfx("sfx_clique")
	_escalar(1.08)


func _escalar(alvo: float) -> void:
	pivot_offset = Vector2(size.x / 2.0, size.y)
	create_tween().tween_property(self, "scale", Vector2.ONE * alvo, 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _nome_rotulo(especie: EspecieArvore) -> String:
	var nome := especie.nome if especie != null else "Árvore"
	if nome.to_lower().begins_with("ipê"):
		return "Ipê"
	if nome.to_lower().begins_with("pequi"):
		return "Pequi"
	return nome.substr(0, 10) + "…" if nome.length() > 10 else nome


func aplicar(arvore: ArvorePlantada, selecionado: bool) -> void:
	text = ""
	_plantada = arvore != null
	_selecionado = selecionado
	var especie: EspecieArvore = arvore.especie if _plantada else null
	_rotulo.text = _nome_rotulo(especie) if _plantada else "Plantar"
	if _plantada:
		tooltip_text = "%s: +%d bem-estar, +%d visitantes. Clique para ver a ficha." % [
			especie.nome if especie != null else "",
			especie.bonus_bem_estar if especie != null else 0,
			especie.bonus_visitantes if especie != null else 0]
		_icone.texture = especie.carregar_sprite() if especie != null else null
	else:
		tooltip_text = "Ponto de plantio. Selecione para plantar uma espécie nativa."
		_icone.texture = load("res://assets/art/arvores/muda.png") as Texture2D
	# muda é menor: ocupa só a parte de baixo
	_icone.offset_top = -14 if _plantada else 34
	_icone.offset_left = -2 if _plantada else 22
	_icone.offset_right = 2 if _plantada else -22
	_icone.offset_bottom = -14 if _plantada else -16
	_rotulo.add_theme_color_override("font_color", TemaUI.AMBAR_CLARO if _plantada else TemaUI.TEXTO)

	var ipe := _plantada and especie != null and especie.nome.to_lower().begins_with("ipê")
	_atualizar_petalas(ipe)

	if not _ja_aplicado:
		# estado inicial da cena (ex.: fase carregada com árvores): sem animação
		_ja_aplicado = true
		_estava_plantada = _plantada
	elif _plantada and not _estava_plantada:
		# a árvore só "brota" quando o aviso de plantio for fechado (animar_plantio)
		_estava_plantada = true
		_plantio_pendente = true
		_icone.scale = Vector2.ZERO
	elif not _plantada:
		_estava_plantada = false
		_plantio_pendente = false
		_icone.scale = Vector2.ONE
	queue_redraw()


## Muda vira árvore com squash-and-stretch, folhas e poeira.
func animar_plantio() -> void:
	if not _plantio_pendente:
		return
	_plantio_pendente = false
	Juice.brotar(_icone, 0.6)
	var base := get_global_transform_with_canvas() * Vector2(size.x / 2.0, size.y - 18.0)
	Juice.rajada("folha_anim", base - Vector2(0, 30), 12, 150.0, 200.0, 2.5, 1.1, 6)
	Juice.animacao_unica("poeira_anel", 8, base, 3.0, 18.0)


func _atualizar_petalas(ativo: bool) -> void:
	if not ativo:
		if _petalas != null:
			_petalas.queue_free()
		_petalas = null
		return
	if _petalas != null:
		return
	_petalas = CPUParticles2D.new()
	_petalas.name = "Petalas"
	_petalas.texture = load("res://assets/art/fx/petala.png") as Texture2D
	_petalas.amount = 2 if Preferencias.reduzir_movimento() else 5
	_petalas.lifetime = 3.2
	_petalas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_petalas.emission_rect_extents = Vector2(30, 14)
	_petalas.direction = Vector2.DOWN
	_petalas.spread = 30.0
	_petalas.initial_velocity_min = 6.0
	_petalas.initial_velocity_max = 18.0
	_petalas.gravity = Vector2(10.0, 14.0)
	_petalas.scale_amount_min = 1.5
	_petalas.scale_amount_max = 2.5
	_petalas.angular_velocity_min = -90.0
	_petalas.angular_velocity_max = 90.0
	_petalas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_petalas.position = Vector2(46, 22)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	_petalas.color_ramp = fade
	add_child(_petalas)


func _process(delta: float) -> void:
	if not _selecionado and not has_focus():
		return
	_tempo += delta
	queue_redraw()


func _draw() -> void:
	var base := Vector2(size.x / 2.0, size.y - 20.0)
	# sombra da copa / cova de plantio
	draw_set_transform(base, 0.0, Vector2(1.0, 0.32))
	if _plantada:
		draw_circle(Vector2.ZERO, 34.0, Color(0.05, 0.08, 0.03, 0.30))
	else:
		draw_circle(Vector2.ZERO, 26.0, Color(0.45, 0.30, 0.18, 0.75))
		draw_circle(Vector2.ZERO, 20.0, Color(0.36, 0.23, 0.13, 0.85))
	if _selecionado or has_focus():
		var pulso := 0.5 + 0.5 * sin(_tempo * 4.5)
		var cor := Color(TemaUI.AMBAR_CLARO, 0.55 + 0.45 * pulso) if _selecionado else Color(1, 1, 1, 0.6)
		draw_arc(Vector2.ZERO, 40.0 + pulso * 3.0, 0.0, TAU, 48, cor, 3.0 / 0.32 * 0.45)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
