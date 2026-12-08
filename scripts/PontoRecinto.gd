class_name PontoRecinto
extends Button
## Ponto do mapa onde um recinto pode ser construído. Desenha o terreno e a cerca de
## madeira (com animação de construção), mostra o animal vivo andando lá dentro e
## destaca a seleção com um contorno pulsante.

enum EstadoPonto { LIVRE, BLOQUEADO, CONSTRUIDO }

const MADEIRA := Color(0.58, 0.40, 0.22)
const MADEIRA_CLARA := Color(0.74, 0.55, 0.32)
const MADEIRA_ESCURA := Color(0.30, 0.20, 0.11)
const CAPIM := Color(0.56, 0.60, 0.30)
const TERRA := Color(0.70, 0.50, 0.32)

const MARGEM := 8.0
const ESPACO_POSTES := 26.0

var animal: AnimalVivo

var _titulo: Label
var _detalhe: Label
var _selo: Label
var _especie_animal: EspecieAnimal

var _estado := -1 # -1 = ainda não aplicado
var _selecionado := false
var _progresso := 1.0
var _construcao_pendente := false
var _tempo := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	var vazio := StyleBoxEmpty.new()
	for nome in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(nome, vazio)

	_titulo = Label.new()
	_titulo.name = "Titulo"
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.anchor_left = 0.14
	_titulo.anchor_top = 1
	_titulo.anchor_right = 0.86
	_titulo.anchor_bottom = 1
	_titulo.offset_top = -50
	_titulo.offset_bottom = -24
	var placa := StyleBoxFlat.new()
	placa.bg_color = MADEIRA
	placa.border_color = MADEIRA_ESCURA
	placa.content_margin_left = 6
	placa.content_margin_right = 6
	placa.set_border_width_all(2)
	placa.border_width_top = 1
	placa.set_corner_radius_all(4)
	placa.shadow_color = Color(0, 0, 0, 0.3)
	placa.shadow_size = 2
	placa.shadow_offset = Vector2(0, 2)
	_titulo.add_theme_stylebox_override("normal", placa)
	_titulo.add_theme_font_size_override("font_size", 15)
	_titulo.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84))
	_titulo.add_theme_color_override("font_shadow_color", Color(0.2, 0.12, 0.05, 0.8))
	_titulo.add_theme_constant_override("shadow_offset_y", 1)
	var negrito := load("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf") as FontFile
	if negrito != null:
		_titulo.add_theme_font_override("font", negrito)
	add_child(_titulo)

	_detalhe = _novo_rotulo_contornado("Detalhe", 11)
	_detalhe.anchor_left = 0
	_detalhe.anchor_top = 1
	_detalhe.anchor_right = 1
	_detalhe.anchor_bottom = 1
	_detalhe.offset_left = 4
	_detalhe.offset_right = -4
	_detalhe.offset_top = -23
	_detalhe.offset_bottom = -4
	add_child(_detalhe)

	_selo = _novo_rotulo_contornado("Selo", 11)
	_selo.anchor_right = 1
	_selo.offset_left = 6
	_selo.offset_right = -6
	_selo.offset_top = 6
	_selo.offset_bottom = 24
	add_child(_selo)

	mouse_entered.connect(_ao_entrar_mouse)
	mouse_exited.connect(_escalar.bind(1.0))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(func() -> void: pivot_offset = size / 2.0)


func _ao_entrar_mouse() -> void:
	AudioManager.tocar_sfx("sfx_clique")
	_escalar(1.035)


static func _novo_rotulo_contornado(nome: String, tamanho: int) -> Label:
	var l := Label.new()
	l.name = nome
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.10, 0.05, 0.95))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _escalar(alvo: float) -> void:
	pivot_offset = size / 2.0
	create_tween().tween_property(self, "scale", Vector2.ONE * alvo, 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func aplicar(titulo: String, detalhe: String, estado: int, selecionado: bool, especie: EspecieAnimal, bem_estar: int) -> void:
	text = ""
	tooltip_text = detalhe
	_titulo.text = titulo
	_detalhe.text = detalhe
	match estado:
		EstadoPonto.LIVRE:
			_selo.text = "LIVRE · clique para construir"
		EstadoPonto.CONSTRUIDO:
			_selo.text = "ACOLHENDO"
		_:
			_selo.text = "BLOQUEADO"
	_selo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if estado == EstadoPonto.CONSTRUIDO else HORIZONTAL_ALIGNMENT_CENTER
	_selecionado = selecionado

	var anterior := _estado
	_estado = estado

	if estado == EstadoPonto.CONSTRUIDO:
		if animal == null or _especie_animal != especie:
			if animal != null:
				animal.queue_free()
			_especie_animal = especie
			animal = AnimalVivo.new()
			animal.name = "Animal"
			animal.anchor_right = 1
			animal.anchor_bottom = 1
			animal.offset_left = MARGEM + 2
			animal.offset_right = -MARGEM - 2
			animal.offset_top = 18
			animal.offset_bottom = -40
			add_child(animal)
			move_child(animal, 0)
			animal.configurar(especie)
			if anterior == EstadoPonto.LIVRE:
				_preparar_construcao()
		animal.bem_estar = bem_estar
	else:
		if animal != null:
			animal.queue_free()
		animal = null
		_especie_animal = null
		_progresso = 1.0

	mouse_default_cursor_shape = Control.CURSOR_ARROW if estado == EstadoPonto.BLOQUEADO else Control.CURSOR_POINTING_HAND
	modulate = Color(0.8, 0.8, 0.76) if estado == EstadoPonto.BLOQUEADO else Color.WHITE
	queue_redraw()


## Recinto recém-comprado: fica vazio até [method animar_construcao] (após o aviso).
func _preparar_construcao() -> void:
	_construcao_pendente = true
	_progresso = 0.0
	animal.visible = false


## Postes surgem um a um, levanta poeira e o animal entra pelo portão.
func animar_construcao() -> void:
	if not _construcao_pendente or animal == null:
		return
	_construcao_pendente = false
	var t := create_tween()
	t.tween_method(_definir_progresso, 0.0, 1.0, 0.9)
	t.tween_callback(_fim_da_construcao)


func _definir_progresso(p: float) -> void:
	_progresso = p
	queue_redraw()


func _fim_da_construcao() -> void:
	var g := get_global_transform_with_canvas()
	for x in [0.2, 0.5, 0.8]:
		Juice.animacao_unica("poeira_anel", 8, g * Vector2(size.x * x, size.y * 0.68), 3.0, 18.0)
	Juice.animacao_unica("fumaca", 6, g * Vector2(size.x * 0.5, size.y * 0.45), 3.0, 12.0)
	Juice.tremer(self, 3.0, 0.2)
	if animal != null:
		animal.visible = true
		animal.entrar()


func _process(delta: float) -> void:
	if not _selecionado and not has_focus():
		return
	_tempo += delta
	queue_redraw()


func _draw() -> void:
	if _estado < 0:
		return
	var area := Rect2(Vector2.ZERO, size).grow(-MARGEM)

	match _estado:
		EstadoPonto.CONSTRUIDO:
			_desenhar_chao(area, CAPIM, 0.95)
			_desenhar_terra(area)
			_desenhar_cerca(area, _progresso)
		EstadoPonto.LIVRE:
			_desenhar_chao(area, TERRA, 0.38)
			_desenhar_estacas(area)
		_:
			_desenhar_chao(area, Color(0.18, 0.20, 0.16), 0.55)

	if _selecionado or has_focus():
		var pulso := 0.55 + 0.45 * sin(_tempo * 4.5)
		var cor := Color(TemaUI.AMBAR_CLARO, 0.5 + 0.5 * pulso) if _selecionado else Color(1, 1, 1, 0.55)
		var largura := 3.0 + pulso * 1.5 if _selecionado else 2.0
		var anel := StyleBoxFlat.new()
		anel.draw_center = false
		anel.border_color = cor
		anel.set_border_width_all(roundi(largura))
		anel.set_corner_radius_all(12)
		draw_style_box(anel, Rect2(Vector2.ZERO, size).grow(-2.0))


func _desenhar_chao(area: Rect2, cor: Color, alfa: float) -> void:
	var chao := StyleBoxFlat.new()
	chao.bg_color = Color(cor, alfa)
	chao.set_corner_radius_all(10)
	draw_style_box(chao, area)


func _desenhar_terra(area: Rect2) -> void:
	# mancha de terra batida onde o animal anda
	var c := Vector2(area.get_center().x, area.position.y + area.size.y * 0.55)
	draw_set_transform(c, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, area.size.x * 0.42, Color(TERRA, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# tufos de capim
	var rng := RandomNumberGenerator.new()
	rng.seed = get_index() * 97 + 13
	for i in 9:
		var p := area.position + Vector2(rng.randf_range(10, area.size.x - 10), rng.randf_range(area.size.y * 0.2, area.size.y * 0.62))
		var cor := Color(0.40, 0.48, 0.22, 0.9)
		draw_line(p, p + Vector2(-3, -6), cor, 2.0)
		draw_line(p, p + Vector2(0, -8), cor, 2.0)
		draw_line(p, p + Vector2(3, -6), cor, 2.0)


func _desenhar_cerca(area: Rect2, progresso: float) -> void:
	var postes := _postes(area)
	var visiveis := progresso * postes.size()
	var trilho := Color(MADEIRA, clampf(progresso * 1.5 - 0.5, 0.0, 1.0))
	if trilho.a > 0.0:
		var a := area.position + Vector2(0, 6)
		var b := area.end - Vector2(0, 6)
		# trilhos de cima/baixo e laterais (portão aberto no meio da esquerda)
		for y in [a.y, a.y + 7, b.y - 7, b.y]:
			draw_line(Vector2(a.x, y), Vector2(b.x, y), trilho, 3.0)
		draw_line(Vector2(b.x, a.y), Vector2(b.x, b.y), trilho, 3.0)
		var portao_topo := area.position.y + area.size.y * 0.35
		var portao_base := area.position.y + area.size.y * 0.62
		draw_line(Vector2(a.x, a.y), Vector2(a.x, portao_topo), trilho, 3.0)
		draw_line(Vector2(a.x, portao_base), Vector2(a.x, b.y), trilho, 3.0)

	for i in postes.size():
		var local := clampf(visiveis - i, 0.0, 1.0)
		if local <= 0.0:
			break
		# "pop" do poste: cresce passando um pouco do tamanho
		var s := sin(local * PI * 0.75) / sin(PI * 0.75) if local < 1.0 else 1.0
		_desenhar_poste(postes[i], s)


func _desenhar_poste(p: Vector2, s: float) -> void:
	var w := 6.0 * s
	var h := 14.0 * s
	var r := Rect2(p.x - w / 2.0, p.y - h + 4.0, w, h)
	draw_rect(r.grow(1.0), MADEIRA_ESCURA)
	draw_rect(r, MADEIRA)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0 * s)), MADEIRA_CLARA)


func _postes(area: Rect2) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	var a := area.position + Vector2(0, 6)
	var b := area.end - Vector2(0, 6)
	var nx := maxi(2, roundi((b.x - a.x) / ESPACO_POSTES))
	var ny := maxi(2, roundi((b.y - a.y) / ESPACO_POSTES))
	for i in range(0, nx + 1):
		lista.append(Vector2(lerpf(a.x, b.x, float(i) / nx), a.y))
	for j in range(1, ny + 1):
		lista.append(Vector2(b.x, lerpf(a.y, b.y, float(j) / ny)))
	for i in range(nx - 1, -1, -1):
		lista.append(Vector2(lerpf(a.x, b.x, float(i) / nx), b.y))
	for j in range(ny - 1, 0, -1):
		var y := lerpf(a.y, b.y, float(j) / ny)
		var portao := y > area.position.y + area.size.y * 0.35 and y < area.position.y + area.size.y * 0.62
		if not portao:
			lista.append(Vector2(a.x, y))
	return lista


func _desenhar_estacas(area: Rect2) -> void:
	# lote demarcado: estacas e corda tracejada
	var corda := Color(0.93, 0.86, 0.66, 0.85)
	var r := area.grow(-4.0)
	draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), corda, 2.0, 6.0)
	draw_dashed_line(Vector2(r.end.x, r.position.y), r.end, corda, 2.0, 6.0)
	draw_dashed_line(r.end, Vector2(r.position.x, r.end.y), corda, 2.0, 6.0)
	draw_dashed_line(Vector2(r.position.x, r.end.y), r.position, corda, 2.0, 6.0)
	for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		draw_rect(Rect2(p.x - 3, p.y - 8, 6, 12), MADEIRA_ESCURA)
		draw_rect(Rect2(p.x - 2, p.y - 7, 4, 10), MADEIRA)
