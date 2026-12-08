extends Node
## Estado da partida entre as fases (autoload SessaoPartida). Fica em memória
## (o GDD não pede save em disco): saldo, recintos, árvores, fase atual e um
## snapshot do início da fase para reiniciar.

const ULTIMA_FASE := 3

var em_partida := false
var fase_atual := 1
var saldo := 0
var recintos: Array[Recinto] = []
var arvores: Array[ArvorePlantada] = []

var saldo_inicio_fase := 0
var snapshot_recintos: Array[Recinto] = []
var snapshot_arvores: Array[ArvorePlantada] = []
var snapshot_saldo := 0


func carregar_parametros(fase: int) -> ParametrosFase:
	var caminho := "res://data/parametros_fase_%d.tres" % fase
	if ResourceLoader.exists(caminho):
		return load(caminho) as ParametrosFase
	var p := ParametrosFase.new()
	p.numero = fase
	return p


func parametros_atuais() -> ParametrosFase:
	return carregar_parametros(fase_atual)


func iniciar_nova_partida() -> void:
	em_partida = true
	fase_atual = 1
	saldo = carregar_parametros(1).saldo_inicial
	recintos.clear()
	arvores.clear()
	preparar_fase()


## Prepara o estado de início da fase atual. Nas fases 2 e 3 aplica o apoio
## de transição e faz uma "avaliação veterinária" que eleva as necessidades
## ao mínimo, para uma vitória apertada não tornar a fase seguinte impossível.
func preparar_fase() -> void:
	var p := carregar_parametros(fase_atual)

	if fase_atual > 1:
		saldo += p.apoio_transicao
		for r in recintos:
			if not r.construido:
				continue
			for i in r.necessidades.size():
				r.necessidades[i] = maxi(r.necessidades[i], p.necessidade_minima_transicao)

	var modelo := p.animal
	if modelo == null:
		modelo = EspecieAnimal.new()
		modelo.nome = "Animal"
	for id in range(1, maxi(1, p.numero_recintos) + 1):
		var existe := false
		for r in recintos:
			if r.id == id:
				existe = true
				break
		if not existe:
			recintos.append(Recinto.new(id, modelo))

	saldo_inicio_fase = saldo
	snapshot_saldo = saldo
	snapshot_recintos = _clonar_recintos(recintos)
	snapshot_arvores = _clonar_arvores(arvores)


func criar_simulacao() -> Simulacao:
	return Simulacao.new(parametros_atuais(), saldo, recintos, arvores)


func aplicar_resultado(sim: Simulacao) -> void:
	saldo = sim.saldo
	recintos = sim.clonar_recintos()
	arvores = sim.clonar_arvores()


## Grava o resultado e prepara a fase seguinte. Devolve false quando a fase era a última.
func concluir_fase(sim: Simulacao) -> bool:
	aplicar_resultado(sim)
	if fase_atual >= ULTIMA_FASE:
		em_partida = false
		return false

	fase_atual += 1
	preparar_fase()
	return true


func reiniciar_fase() -> void:
	saldo = snapshot_saldo
	recintos = _clonar_recintos(snapshot_recintos)
	arvores = _clonar_arvores(snapshot_arvores)


func encerrar_partida() -> void:
	em_partida = false


static func _clonar_recintos(origem: Array[Recinto]) -> Array[Recinto]:
	var lista: Array[Recinto] = []
	for r in origem:
		lista.append(r.clonar())
	return lista


static func _clonar_arvores(origem: Array[ArvorePlantada]) -> Array[ArvorePlantada]:
	var lista: Array[ArvorePlantada] = []
	for a in origem:
		lista.append(a.clonar())
	return lista
