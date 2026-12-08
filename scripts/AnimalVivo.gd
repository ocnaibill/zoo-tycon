class_name AnimalVivo
extends Control
## Animal animado dentro do recinto: alterna entre parado (respirando) e passeios curtos,
## vira para o lado em que anda e reage aos cuidados. O bem-estar muda o comportamento:
## animal bem cuidado anda mais e às vezes mostra um coração; animal mal cuidado fica
## lento, apagado e mostra um balão triste. É só apresentação: não altera a simulação.

const FPS_ANDAR := 10.0
const FPS_PARADO := 6.0

enum Estado { PARADO, ANDANDO }

## Bem-estar do recinto (0–100); controla velocidade, cor e balões.
var bem_estar := 75

var _rng := RandomNumberGenerator.new()
var _img: TextureRect
var _atlas: AtlasTexture
var _folha_andar: Texture2D
var _folha_parado: Texture2D
var _largura := 64
var _escala := 2.0
var _quadro := Vector2.ZERO

var _estado := Estado.PARADO
var _tempo_estado := 0.0
var _tempo_quadro := 0.0
var _quadro_atual := 0
var _alvo_x := 0.0
var _respira := 0.0
var _proximo_balao := 0.0
var _entrando := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_proximo_balao = _rng.randf_range(4.0, 9.0)


func configurar(especie: EspecieAnimal) -> void:
	if especie != null:
		_folha_andar = especie.carregar_folha(especie.sprite_andar)
		_folha_parado = especie.carregar_folha(especie.sprite_parado)
		_largura = especie.largura_quadro
		_escala = especie.escala_mapa
	if _folha_parado == null:
		_folha_parado = _folha_andar
	if _folha_andar == null:
		return

	_quadro = Vector2(_largura, _folha_andar.get_height())
	_atlas = AtlasTexture.new()
	_atlas.atlas = _folha_parado
	_atlas.region = Rect2(Vector2.ZERO, _quadro)
	_img = TextureRect.new()
	_img.texture = _atlas
	_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_SCALE
	_img.size = _quadro * _escala
	_img.pivot_offset = Vector2(_img.size.x / 2.0, _img.size.y)
	add_child(_img)
	resized.connect(_reposicionar)
	_reposicionar.call_deferred()


func _chao() -> float:
	return size.y * 0.72


func _min_x() -> float:
	return 2.0


func _max_x() -> float:
	var largura_img := _img.size.x if _img != null else 0.0
	return maxf(_min_x(), size.x - largura_img - 2.0)


func _ritmo() -> float:
	if bem_estar < 45:
		return 0.45
	if bem_estar < 65:
		return 0.75
	return 1.0


func _reposicionar() -> void:
	if _img == null or _entrando:
		return
	var x := (_min_x() + _max_x()) / 2.0 if _img.position.x == 0 else _img.position.x
	x = clampf(x, _min_x(), _max_x())
	_img.position = Vector2(x, _chao() - _img.size.y)


## Entra pelo portão (borda esquerda) andando até o meio do recinto.
func entrar() -> void:
	if _img == null:
		return
	_entrando = true
	_img.position = Vector2(-_img.size.x, _chao() - _img.size.y)
	_alvo_x = (_min_x() + _max_x()) / 2.0
	_mudar_para(Estado.ANDANDO)


## Pulinho de alegria com squash-and-stretch e um coração.
func reagir() -> void:
	if _img == null:
		return
	var base_y := _chao() - _img.size.y
	var t := _img.create_tween()
	t.tween_property(_img, "scale", Vector2(1.15, 0.85), 0.08)
	t.tween_property(_img, "scale", Vector2(0.9, 1.12), 0.1)
	t.parallel().tween_property(_img, "position:y", base_y - 14.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_img, "position:y", base_y, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(_img, "scale", Vector2(1.12, 0.88), 0.16)
	t.tween_property(_img, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Juice.flutuar(Juice.tex("emote_feliz"), posicao_cabeca(), 3.0)


## Ponto acima da cabeça do animal, em coordenadas globais de canvas.
func posicao_cabeca() -> Vector2:
	if _img == null:
		return get_global_transform_with_canvas() * (size / 2.0)
	var local := _img.position + Vector2(_img.size.x * (0.7 if _img.flip_h else 0.3), 0.0)
	return get_global_transform_with_canvas() * local


func _mudar_para(estado: Estado) -> void:
	_estado = estado
	_tempo_estado = _rng.randf_range(1.5, 4.0) / _ritmo() if estado == Estado.PARADO else 0.0
	_quadro_atual = 0
	_tempo_quadro = 0.0
	if _atlas != null:
		_atlas.atlas = _folha_andar if estado == Estado.ANDANDO else _folha_parado
	if estado == Estado.ANDANDO and not _entrando:
		# passeio curto para um ponto aleatório
		_alvo_x = _rng.randf_range(_min_x(), _max_x())


func _process(delta: float) -> void:
	if _img == null:
		return
	var folha := _atlas.atlas
	var total := maxi(1, folha.get_width() / _largura)

	# quadros
	_tempo_quadro += delta
	var fps := (FPS_ANDAR if _estado == Estado.ANDANDO else FPS_PARADO) * _ritmo()
	if _tempo_quadro >= 1.0 / fps:
		_tempo_quadro = 0.0
		_quadro_atual = (_quadro_atual + 1) % total
		_atlas.region = Rect2(_quadro_atual * _largura, 0, _quadro.x, _quadro.y)

	# cor: animal com bem-estar baixo fica apagado
	var alvo_cor := Color(0.78, 0.78, 0.84) if bem_estar < 45 else Color.WHITE
	_img.self_modulate = _img.self_modulate.lerp(alvo_cor, delta * 3.0)

	if _estado == Estado.ANDANDO:
		var vel := (70.0 if _entrando else 42.0) * _ritmo()
		var x := _img.position.x
		var dir := signf(_alvo_x - x)
		_img.flip_h = dir > 0 # as folhas olham para a esquerda
		x += dir * vel * delta
		if (dir > 0 and x >= _alvo_x) or (dir < 0 and x <= _alvo_x) or dir == 0:
			x = _alvo_x
			if _entrando:
				_entrando = false
				Juice.flutuar(Juice.tex("emote_coracao"), posicao_cabeca(), 3.0)
			_mudar_para(Estado.PARADO)
		_img.position = Vector2(x, _chao() - _img.size.y)
	else:
		# respiração: leve estica-encolhe vertical a partir das patas
		_respira += delta * 2.4 * _ritmo()
		if not Preferencias.reduzir_movimento():
			_img.scale = Vector2(1.0, 1.0 + sin(_respira) * 0.025)
		_tempo_estado -= delta
		if _tempo_estado <= 0.0:
			_mudar_para(Estado.ANDANDO)

	# balões de humor de vez em quando
	_proximo_balao -= delta
	if _proximo_balao <= 0.0:
		_proximo_balao = _rng.randf_range(7.0, 13.0)
		if bem_estar >= 75:
			Juice.flutuar(Juice.tex("emote_coracao"), posicao_cabeca(), 3.0)
		elif bem_estar < 45:
			var emote := "emote_triste" if _rng.randf() < 0.5 else "emote_zzz"
			Juice.flutuar(Juice.tex(emote), posicao_cabeca(), 3.0, 18.0, 1.6)

	queue_redraw()


func _draw() -> void:
	if _img == null:
		return
	# sombra oval sob as patas
	var c := Vector2(_img.position.x + _img.size.x / 2.0, _chao() - 2.0)
	var raio := _img.size.x * 0.32
	draw_set_transform(c, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, raio, Color(0.05, 0.07, 0.03, 0.28))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
