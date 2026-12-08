class_name AmbienteMapa
extends Control
## Vida de fundo do mapa, só decorativa: cupinzeiros, capim, arbustos, flores e pedras
## (Ninja Adventure, CC0) balançando ao vento, sombras de nuvem passando e borboletas.
## Fica entre o fundo e os recintos.

# posições relativas (0–1, base do sprite) escolhidas para não ficar sob recintos, árvores e lagoa
const CUPINZEIROS: Array[Vector2] = [Vector2(0.385, 0.47), Vector2(0.95, 0.47), Vector2(0.27, 0.93), Vector2(0.86, 0.90)]

# [sprite do cenário, posição, balança ao vento?]
const PLANTAS := [
	["capim_alto_a", Vector2(0.06, 0.47), true], ["capim_alto_b", Vector2(0.20, 0.50), true],
	["capim_alto_c", Vector2(0.31, 0.46), true], ["capim_alto_a", Vector2(0.47, 0.45), true],
	["capim_alto_a", Vector2(0.92, 0.53), true], ["capim_alto_b", Vector2(0.97, 0.74), true],
	["capim_alto_b", Vector2(0.95, 0.97), true], ["capim_alto_c", Vector2(0.70, 0.99), true],
	["arbusto_a", Vector2(0.38, 0.41), true], ["arbusto_b", Vector2(0.61, 0.41), true],
	["arbusto_a", Vector2(0.88, 0.99), true], ["capim_alto_c", Vector2(0.72, 0.46), true],
	["girassol", Vector2(0.88, 0.48), true], ["flor_vermelha", Vector2(0.27, 0.47), true],
	["margarida_fixa", Vector2(0.99, 0.86), true], ["flor_vermelha", Vector2(0.03, 0.99), true],
	["pedra_laranja", Vector2(0.975, 0.61), false], ["pedra_laranja", Vector2(0.31, 0.99), false],
	["pedra_areia", Vector2(0.02, 0.56), false],
]

const MARGARIDAS: Array[Vector2] = [Vector2(0.12, 0.51), Vector2(0.78, 0.99), Vector2(0.66, 0.47)]

var _rng := RandomNumberGenerator.new()
var _borboletas: Array[Borboleta] = []
var _nuvens: Array[Dictionary] = [] # { pos: Vector2, raio: float, vel: float }
var _margaridas: Array[AtlasTexture] = []
var _tempo_margarida := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 7
	var vento := load("res://assets/shaders/balanco_vento.gdshader") as Shader
	var reduzido := Preferencias.reduzir_movimento()

	var cupim := load("res://assets/art/cenario/cupinzeiro.png") as Texture2D
	for p in CUPINZEIROS:
		_adicionar(cupim, p, 3.0, null)

	for i in PLANTAS.size():
		var nome: String = PLANTAS[i][0]
		var pos: Vector2 = PLANTAS[i][1]
		var balanca: bool = PLANTAS[i][2]
		var m: ShaderMaterial = null
		if balanca:
			m = ShaderMaterial.new()
			m.shader = vento
			m.set_shader_parameter("fase", i * 0.9)
			m.set_shader_parameter("amplitude", 0.0 if reduzido else 2.0)
			m.set_shader_parameter("velocidade", 1.6 + (i % 3) * 0.3)
		_adicionar(load("res://assets/art/cenario/%s.png" % nome) as Texture2D, pos, 2.0, m)

	# margaridas animadas (folha de 4 quadros do Ninja Adventure)
	var folha_margarida := load("res://assets/art/fx/margarida.png") as Texture2D
	for ancora in MARGARIDAS:
		var atlas := AtlasTexture.new()
		atlas.atlas = folha_margarida
		atlas.region = Rect2(0, 0, 16, 16)
		_margaridas.append(atlas)
		_adicionar(atlas, ancora, 2.0, null)

	var asa_a := load("res://assets/art/fx/borboleta_a.png") as Texture2D
	var asa_b := load("res://assets/art/fx/borboleta_b.png") as Texture2D
	var quantas := 1 if reduzido else 3
	for i in quantas:
		var cor := Color.from_hsv(_rng.randf_range(0.05, 0.16), 0.5, 1.0)
		var b := Borboleta.new(asa_a, asa_b, _rng.randf_range(0.0, 100.0), cor)
		add_child(b)
		_borboletas.append(b)

	for i in 3:
		_nuvens.append({
			"pos": Vector2(_rng.randf_range(0.0, 1.0), _rng.randf_range(0.1, 0.9)),
			"raio": _rng.randf_range(110.0, 170.0),
			"vel": _rng.randf_range(0.008, 0.014),
		})


func _adicionar(textura: Texture2D, ancora: Vector2, escala: float, material_item: Material) -> void:
	if textura == null:
		return
	var tam := textura.get_size() * escala
	var r := TextureRect.new()
	r.texture = textura
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.anchor_left = ancora.x
	r.anchor_right = ancora.x
	r.anchor_top = ancora.y
	r.anchor_bottom = ancora.y
	r.offset_left = -tam.x / 2.0
	r.offset_right = tam.x / 2.0
	r.offset_top = -tam.y
	r.offset_bottom = 0
	r.material = material_item
	add_child(r)


func _process(delta: float) -> void:
	var fator := 0.3 if Preferencias.reduzir_movimento() else 1.0
	for nuvem in _nuvens:
		var pos: Vector2 = nuvem.pos
		pos.x += nuvem.vel * delta * fator
		if pos.x > 1.25:
			pos.x = -0.25
		nuvem.pos = pos
	for b in _borboletas:
		b.voar(delta, size)
	_tempo_margarida += delta
	for i in _margaridas.size():
		var q := int(_tempo_margarida * 4.0 + i) % 4
		_margaridas[i].region = Rect2(q * 16, 0, 16, 16)
	queue_redraw()


func _draw() -> void:
	# sombras suaves de nuvem atravessando o mapa
	for nuvem in _nuvens:
		var pos: Vector2 = nuvem.pos
		var raio: float = nuvem.raio
		var c := Vector2(pos.x * size.x, pos.y * size.y)
		draw_set_transform(c, 0.0, Vector2(1.6, 0.7))
		draw_circle(Vector2.ZERO, raio, Color(0.08, 0.12, 0.05, 0.07))
		draw_circle(Vector2(raio * 0.5, -raio * 0.2), raio * 0.7, Color(0.08, 0.12, 0.05, 0.05))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Borboleta que bate asas e passeia em curvas suaves pelo mapa.
class Borboleta:
	extends TextureRect

	var _a: Texture2D
	var _b: Texture2D
	var _t := 0.0

	func _init(a: Texture2D, b: Texture2D, fase: float, cor: Color) -> void:
		_a = a
		_b = b
		_t = fase
		texture = a
		modulate = cor
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_SCALE
		size = a.get_size() * 2.0

	func voar(dt: float, area: Vector2) -> void:
		_t += dt
		texture = _a if int(_t * 9.0) % 2 == 0 else _b
		var x := (sin(_t * 0.13) * 0.42 + 0.5) * area.x
		var y := (sin(_t * 0.21 + 1.3) * 0.38 + 0.5) * area.y + sin(_t * 3.1) * 6.0
		position = Vector2(x, y)
