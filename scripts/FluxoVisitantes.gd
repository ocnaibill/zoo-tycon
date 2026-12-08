class_name FluxoVisitantes
extends Control
## Visitantes decorativos: entram pela esquerda, caminham pela trilha até um recinto
## construído, observam por um instante (reagindo ao bem-estar do animal) e vão embora.
## O ritmo acompanha os visitantes calculados pela simulação; não há pathfinding nem
## simulação individual.

const MAXIMO_EM_CENA := 12
const VELOCIDADE := 95.0
const VISITANTES_POR_SEGUNDO_BASE := 30.0
const CELULA := 16
const ESCALA := 2.0

# linhas das folhas de pessoas: baixo, direita, esquerda, cima (4 passos por linha)
const BAIXO := 0
const DIREITA := 1
const ESQUERDA := 2
const CIMA := 3

var _rng := RandomNumberGenerator.new()
var _destinos: Array[Dictionary] = [] # { pos: Vector2, bem_estar: int }
var _folhas: Array[Texture2D] = []
var _y_trilha := 300.0
var _intervalo := 0.0
var _acumulado := 0.0


func em_cena() -> int:
	return get_child_count()


func intervalo_entre_chegadas() -> float:
	return _intervalo


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	# todas as folhas de pessoas (no jogo exportado os arquivos aparecem como .png.import/.remap)
	var nomes := {}
	for arquivo in DirAccess.get_files_at("res://assets/art/pessoas"):
		var nome := arquivo.replace(".import", "").replace(".remap", "")
		if nome.ends_with(".png") and not nomes.has(nome):
			nomes[nome] = true
			_folhas.append(load("res://assets/art/pessoas/%s" % nome) as Texture2D)


func configurar(destinos: Array[Vector2], y_trilha: float, bem_estar: Array[int] = []) -> void:
	_destinos.clear()
	for i in destinos.size():
		_destinos.append({ "pos": destinos[i], "bem_estar": bem_estar[i] if i < bem_estar.size() else 70 })
	_y_trilha = y_trilha


## Define o ritmo a partir da quantidade de visitantes da rodada (0 = ninguém entra).
func definir_visitantes(visitantes: int) -> void:
	_intervalo = 0.0 if visitantes <= 0 or _destinos.is_empty() else VISITANTES_POR_SEGUNDO_BASE / visitantes


func _process(delta: float) -> void:
	if _intervalo <= 0.0 or _destinos.is_empty() or _folhas.is_empty():
		return
	_acumulado += delta
	if _acumulado < _intervalo:
		return
	_acumulado = -_rng.randf_range(0.0, _intervalo * 0.8) # chegadas irregulares
	if get_child_count() < MAXIMO_EM_CENA:
		_criar()


func _criar() -> void:
	var alvo: Dictionary = _destinos[_rng.randi_range(0, _destinos.size() - 1)]
	var destino: Vector2 = alvo.pos
	var bem_estar: int = alvo.bem_estar
	var visitante := Visitante.new(_folhas[_rng.randi_range(0, _folhas.size() - 1)])
	add_child(visitante)

	# os pés ficam ~1 px acima da base da célula
	var pes := visitante.size.y - ESCALA
	var y := _y_trilha + _rng.randf_range(-18.0, 16.0) - pes
	var x_destino := destino.x + _rng.randf_range(-70.0, 70.0) - visitante.size.x / 2.0
	var inicio := Vector2(-visitante.size.x, y)
	var chegada := Vector2(x_destino, y)
	# destino.y é a borda do recinto voltada para a trilha: para logo diante da cerca
	var acima := destino.y < _y_trilha
	var portao := Vector2(x_destino, (destino.y + 22.0 if acima else destino.y - 2.0) - pes)
	visitante.position = inicio

	var olhar := CIMA if acima else BAIXO
	var rng := _rng
	var parar := func() -> void:
		visitante.parar(olhar)
		var cabeca := visitante.get_global_transform_with_canvas() * Vector2(visitante.size.x / 2.0, 6.0)
		Juice.flutuar(Juice.tex("moeda"), cabeca, 2.0, 22.0, 0.8)
	var reagir := func() -> void:
		var cabeca := visitante.get_global_transform_with_canvas() * Vector2(visitante.size.x / 2.0, 0.0)
		if bem_estar >= 70:
			Juice.flutuar(Juice.tex("emote_coracao" if rng.randf() < 0.7 else "emote_feliz"), cabeca, 2.5, 26.0)
		elif bem_estar < 45:
			Juice.flutuar(Juice.tex("emote_triste" if rng.randf() < 0.5 else "emote_coracao_partido"), cabeca, 2.5, 18.0, 1.4)

	var t := visitante.create_tween()
	t.set_speed_scale(_rng.randf_range(0.75, 1.3)) # cada um no seu passo: evita fila indiana
	_andar(t, visitante, inicio, chegada, DIREITA)
	_andar(t, visitante, chegada, portao, olhar)
	t.tween_callback(parar)
	t.tween_interval(_rng.randf_range(0.5, 0.9))
	t.tween_callback(reagir)
	t.tween_interval(_rng.randf_range(0.8, 1.8))
	_andar(t, visitante, portao, chegada, BAIXO if acima else CIMA)
	_andar(t, visitante, chegada, inicio, ESQUERDA)
	t.tween_callback(visitante.queue_free)


static func _andar(t: Tween, v: Visitante, de: Vector2, para: Vector2, direcao: int) -> void:
	t.tween_callback(v.andar.bind(direcao))
	t.tween_property(v, "position", para, de.distance_to(para) / VELOCIDADE)


## Um visitante: quadro animado por direção e leve balanço ao andar.
class Visitante:
	extends TextureRect

	var _atlas: AtlasTexture
	var _linha := 0
	var _andando := false
	var _tempo := 0.0

	func _init(folha: Texture2D) -> void:
		_atlas = AtlasTexture.new()
		_atlas.atlas = folha
		_atlas.region = Rect2(0, 0, CELULA, CELULA)
		texture = _atlas
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_SCALE
		size = Vector2(CELULA, CELULA) * ESCALA
		pivot_offset = Vector2(size.x / 2.0, size.y - ESCALA)

	func andar(linha: int) -> void:
		_linha = linha
		_andando = true

	func parar(linha: int) -> void:
		_linha = linha
		_andando = false
		rotation = 0.0
		_atlas.region = Rect2(0, _linha * CELULA, CELULA, CELULA)

	func _process(delta: float) -> void:
		if not _andando:
			return
		_tempo += delta
		var coluna := int(_tempo * 7.0) % 4
		_atlas.region = Rect2(coluna * CELULA, _linha * CELULA, CELULA, CELULA)
		# gingado do passo
		rotation = 0.0 if Preferencias.reduzir_movimento() else sin(_tempo * 14.0) * 0.05
