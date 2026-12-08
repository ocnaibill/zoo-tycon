extends Node
## Prova de balanceamento das três fases. A fase 1 e a fase 2 são enumeradas;
## a fase 3 usa uma heurística gulosa + busca aleatória com semente fixa, porque
## a enumeração completa cresce demais. Também verifica as sequências canônicas
## usadas pelo teste de interface.
## Rode: godot --headless --path . res://scenes/testes/teste_nucleo.tscn

const E := Simulacao.EstadoFase

var _falhas := 0


func _ready() -> void:
	var p1 := _carregar(1)
	var p2 := _carregar(2)
	var p3 := _carregar(3)

	print("== Recursos de conteúdo")
	_confere(p1.animal != null and p1.animal.nome == "Lobo-guará", "fase 1 aponta para o lobo-guará")
	_confere(p2.animal != null and p2.animal.nome == "Tamanduá-bandeira", "fase 2 aponta para o tamanduá-bandeira")
	_confere(p3.animal != null and p3.animal.nome == "Tatu-canastra", "fase 3 aponta para o tatu-canastra")
	_confere(p1.arvore1 != null and p1.arvore1.nome == "Ipê-amarelo-do-cerrado" and p1.arvore2 != null and p1.arvore2.nome == "Pequi", "árvores nativas carregadas")
	_confere(p1.arvore1 != null and p1.arvore1.custo == 120 and p1.arvore1.bonus_bem_estar == 2 and p1.arvore1.bonus_visitantes == 3, "efeitos das árvores carregados")
	_confere(p1.animal != null and not p1.animal.ficha.strip_edges().is_empty() and p1.animal.fontes.contains("http"), "ficha e fontes do animal preenchidas")
	_confere(Simulacao.texto_animais(1) == "1 animal" and Simulacao.texto_animais(2) == "2 animais", "concordância de animal/animais")
	_confere(p1.animal.carregar_sprite() != null and p2.animal.carregar_sprite() != null and p3.animal.carregar_sprite() != null, "sprites dos animais carregam")
	_confere(p1.arvore1.carregar_sprite() != null and p1.arvore2.carregar_sprite() != null, "sprites das árvores carregam")
	_confere(Simulacao.media_arredondada(5, 2) == 2 and Simulacao.media_arredondada(7, 2) == 4 and Simulacao.media_arredondada(10, 3) == 3, "arredondamento igual ao da versão em C# (empate vai para o par)")

	print("\n== FASE 1 — enumeração completa")
	var r1 := _enumerar_fase1(p1)
	var melhor1: Simulacao = r1[0]
	var can1: Simulacao = r1[1]
	_confere(melhor1 != null, "fase 1 tem sequência vencedora")
	_confere(can1 != null, "sequência canônica da fase 1 vence")
	if can1 != null:
		_imprimir("canônica F1", can1)

	print("\n== FASE 2 — enumeração completa a partir da fase 1 canônica")
	var base2 := _criar_base(p2, can1) if can1 != null else null
	_confere(base2 != null, "estado inicial da fase 2 pode ser criado")
	var melhor2: Simulacao = null
	var can2: Simulacao = null
	if base2 != null:
		var r2 := _enumerar_fase2(p2, base2)
		melhor2 = r2[0]
		can2 = r2[1]
	_confere(melhor2 != null, "fase 2 tem sequência vencedora")
	_confere(can2 != null, "sequência canônica da fase 2 vence")
	if can2 != null:
		_imprimir("canônica F2", can2)

	print("\n== FASE 3 — heurística gulosa + busca aleatória")
	var vitoria2 := melhor2 if melhor2 != null else can2
	var base3 := _criar_base(p3, vitoria2) if vitoria2 != null else null
	_confere(base3 != null, "estado inicial da fase 3 pode ser criado")
	if base3 != null:
		var canonica3 := _executar_fase3_canonica(p3, base3)
		_confere(canonica3 != null, "sequência canônica da fase 3 vence")
		if canonica3 != null:
			_imprimir("canônica F3", canonica3)

		var base3_ui := _criar_base(p3, can2) if can2 != null else null
		var canonica3_ui := _executar_fase3_canonica(p3, base3_ui) if base3_ui != null else null
		_confere(canonica3_ui != null, "sequência canônica da fase 3 vence a partir da fase 2 canônica")
		if canonica3_ui != null:
			_imprimir("canônica F3 (fluxo F2)", canonica3_ui)

		var gulosa := _executar_fase3_gulosa(p3, base3)
		_confere(gulosa != null, "fase 3 tem sequência vencedora pela heurística")
		if gulosa != null:
			_imprimir("gulosa F3", gulosa)

		var ruim := _executar_fase3_sem_cuidado(p3, base3)
		_confere(ruim != null and ruim.estado == E.FALHA, "fase 3 tem sequência perdedora (sem cuidado)")

		var busca := _busca_aleatoria_fase3(p3, base3, 3000, 20261124)
		print("== Fase 3 (busca aleatória): %d vitórias, %d derrotas em %d tentativas." % busca)
		_confere(busca[0] > 0, "busca aleatória encontra vitória na fase 3")
		_confere(busca[1] > 0, "busca aleatória encontra derrota na fase 3 (escolhas importam)")

	print("\nRESULTADO: OK" if _falhas == 0 else "\nRESULTADO: %d FALHA(S)" % _falhas)
	get_tree().quit(0 if _falhas == 0 else 1)


func _confere(cond: bool, msg: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + msg)
	if not cond:
		_falhas += 1


static func _carregar(fase: int) -> ParametrosFase:
	var p := load("res://data/parametros_fase_%d.tres" % fase) as ParametrosFase
	if p == null:
		p = ParametrosFase.new()
		p.numero = fase
	return p


static func _bit(mascara: int, c: int) -> bool:
	return (mascara & (1 << c)) != 0


static func _nome(mascara: int) -> String:
	if mascara == 0:
		return "nada"
	var partes: Array[String] = []
	for c in Simulacao.TODOS:
		if _bit(mascara, c):
			partes.append(["Ali", "Agu", "Man"][c])
	return "+".join(partes)


static func _imprimir(rotulo: String, sim: Simulacao) -> void:
	var partes: Array[String] = []
	for r in sim.recintos:
		if r.construido:
			partes.append("R%d nec %s" % [r.id, "/".join(r.necessidades.map(func(v: int) -> String: return str(v)))])
	print("  %s: saldo $%d, bem-estar %d, rodada %d, estado %s; %s" % [
		rotulo, sim.saldo, sim.bem_estar(), sim.rodada, ["EmAndamento", "Vitoria", "Falha"][sim.estado], " | ".join(partes)])


static func _aplicar_mascara(sim: Simulacao, recinto_id: int, mascara: int) -> bool:
	for c in Simulacao.TODOS:
		if _bit(mascara, c) and not sim.alternar(recinto_id, c):
			return false
	return true


# ---------- Fase 1 ----------

## Devolve [simulação, último resumo] ou [null, null] quando a sequência é inválida.
static func _executar_fase1(p: ParametrosFase, construir: int, plano: Array) -> Array:
	var sim := Simulacao.new(p)
	var ultimo: ResumoRodada = null
	for r in range(1, p.rodadas + 1):
		if r == construir and not sim.construir():
			return [null, null]
		if not _aplicar_mascara(sim, 1, plano[r - 1]):
			return [null, null]
		ultimo = sim.encerrar()
	return [sim, ultimo]


## Devolve [melhor vitória, sequência canônica (ou null)].
func _enumerar_fase1(p: ParametrosFase) -> Array:
	var canonica: Simulacao = _executar_fase1(p, 1, [3, 7, 3])[0]
	if canonica != null and canonica.estado != E.VITORIA:
		canonica = null

	var vitorias := 0
	var total := 0
	var bloqueadas := 0
	var derrotas := 0
	var melhor: Simulacao = null
	var opcoes := 8
	var combinacoes := int(pow(opcoes, p.rodadas))

	for construir in range(1, p.rodadas + 2):
		for k in combinacoes:
			var plano := []
			var x := k
			for i in p.rodadas:
				plano.append(x % opcoes)
				@warning_ignore("integer_division")
				x = x / opcoes
			var res := _executar_fase1(p, construir, plano)
			var sim: Simulacao = res[0]
			if sim == null:
				bloqueadas += 1
				continue
			total += 1
			if (res[1] as ResumoRodada).estado == E.VITORIA:
				vitorias += 1
				if melhor == null or sim.saldo > melhor.saldo:
					melhor = sim
			else:
				derrotas += 1

	print("== Estratégias válidas: %d; bloqueadas: %d; vitórias: %d; derrotas: %d." % [total, bloqueadas, vitorias, derrotas])
	_confere(vitorias > 0 and derrotas > 0, "fase 1 tem vitória e derrota")
	if canonica != null:
		_imprimir("F1 canônica", canonica)
	return [melhor, canonica]


# ---------- Fases 2 e 3 ----------

static func _criar_base(p: ParametrosFase, vitoria_anterior: Simulacao) -> Simulacao:
	var recs := vitoria_anterior.clonar_recintos()
	for r in recs:
		if not r.construido:
			continue
		for i in r.necessidades.size():
			r.necessidades[i] = maxi(r.necessidades[i], p.necessidade_minima_transicao)
	return Simulacao.new(p, vitoria_anterior.saldo + p.apoio_transicao, recs, [])


static func _nova(p: ParametrosFase, base_sim: Simulacao) -> Simulacao:
	return Simulacao.new(p, base_sim.saldo, base_sim.recintos, base_sim.arvores)


## plano: [[máscara recinto 1, máscara recinto 2], ...] por rodada.
static func _executar_fase2(p2: ParametrosFase, base_sim: Simulacao, construir_rec2: int, plano: Array) -> Array:
	var sim := _nova(p2, base_sim)
	var ultimo: ResumoRodada = null
	for r in range(1, p2.rodadas + 1):
		if r == construir_rec2 and not sim.construir(2):
			return [null, null]
		if not _aplicar_mascara(sim, 1, plano[r - 1][0]):
			return [null, null]
		if sim.recinto(2).construido and not _aplicar_mascara(sim, 2, plano[r - 1][1]):
			return [null, null]
		ultimo = sim.encerrar()
	return [sim, ultimo]


func _enumerar_fase2(p2: ParametrosFase, base_sim: Simulacao) -> Array:
	var canonica: Simulacao = _executar_fase2(p2, base_sim, 1, [[2, 4], [5, 3], [7, 3]])[0]
	if canonica != null and canonica.estado != E.VITORIA:
		canonica = null

	var melhor: Simulacao = null
	var melhor_build := 0
	var melhor_plano: Array = []
	var total := 0
	var vitorias := 0
	var derrotas := 0

	for construir in range(1, 4):
		for a in 64:
			for b in 64:
				for c in 64:
					var plano := [[a & 7, (a >> 3) & 7], [b & 7, (b >> 3) & 7], [c & 7, (c >> 3) & 7]]
					var res := _executar_fase2(p2, base_sim, construir, plano)
					var sim: Simulacao = res[0]
					if sim == null:
						continue
					total += 1
					if (res[1] as ResumoRodada).estado == E.VITORIA:
						vitorias += 1
						if melhor == null or sim.saldo > melhor.saldo:
							melhor = sim
							melhor_build = construir
							melhor_plano = plano
					else:
						derrotas += 1

	print("== Estratégias válidas: %d; vitórias: %d; derrotas: %d." % [total, vitorias, derrotas])
	_confere(vitorias > 0 and derrotas > 0, "fase 2 tem vitória e derrota")
	if melhor != null:
		var partes: Array[String] = []
		for i in melhor_plano.size():
			partes.append("R%d: %s / %s" % [i + 1, _nome(melhor_plano[i][0]), _nome(melhor_plano[i][1])])
		print("  melhor F2: construir recinto 2 na rodada %d; plano %s" % [melhor_build, " | ".join(partes)])
		_imprimir("melhor F2", melhor)
	if canonica != null:
		_imprimir("F2 canônica", canonica)
	return [melhor, canonica]


static func _plantar_duas(sim: Simulacao, p3: ParametrosFase) -> bool:
	return sim.plantar(1, 1, p3.arvore1) and sim.plantar(2, 1, p3.arvore2)


static func _executar_fase3_canonica(p3: ParametrosFase, base_sim: Simulacao) -> Simulacao:
	var sim := _nova(p3, base_sim)
	if not _plantar_duas(sim, p3) or not sim.construir(3):
		return null
	var plano := [[3, 0, 0], [4, 7, 3], [7, 7, 7]]
	var ultimo: ResumoRodada = null
	for r in range(1, p3.rodadas + 1):
		for id in range(1, 4):
			var rec := sim.recinto(id)
			if rec != null and rec.construido and not _aplicar_mascara(sim, id, plano[r - 1][id - 1]):
				return null
		ultimo = sim.encerrar()
	return sim if ultimo != null and ultimo.estado == E.VITORIA else null


static func _executar_fase3_gulosa(p3: ParametrosFase, base_sim: Simulacao) -> Simulacao:
	var sim := _nova(p3, base_sim)
	if not _plantar_duas(sim, p3):
		return null
	var ultimo: ResumoRodada = null
	for r in range(1, p3.rodadas + 1):
		if r == 1 and not sim.construir(3):
			return null
		for id in range(1, 4):
			var rec := sim.recinto(id)
			if rec == null or not rec.construido:
				continue
			for c in Simulacao.TODOS:
				if sim.pode_alternar(id, c):
					sim.alternar(id, c)
		ultimo = sim.encerrar()
	return sim if ultimo != null and ultimo.estado == E.VITORIA else null


static func _executar_fase3_sem_cuidado(p3: ParametrosFase, base_sim: Simulacao) -> Simulacao:
	var sim := _nova(p3, base_sim)
	if not _plantar_duas(sim, p3) or not sim.construir(3):
		return null
	var ultimo: ResumoRodada = null
	for r in p3.rodadas:
		ultimo = sim.encerrar()
	return sim if ultimo != null and ultimo.estado == E.FALHA else null


## Devolve [vitórias, derrotas, tentativas].
static func _busca_aleatoria_fase3(p3: ParametrosFase, base_sim: Simulacao, n: int, semente: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var vitorias := 0
	var derrotas := 0
	var tentativas := 0

	for i in n:
		var sim := _nova(p3, base_sim)
		if not _plantar_duas(sim, p3):
			continue
		var construir := rng.randi_range(1, 2)
		var valido := true
		var ultimo: ResumoRodada = null

		for r in range(1, p3.rodadas + 1):
			if r == construir and not sim.construir(3):
				valido = false
				break
			for id in range(1, 4):
				var rec := sim.recinto(id)
				if rec == null or not rec.construido:
					continue
				if not _aplicar_mascara(sim, id, rng.randi_range(0, 7)):
					valido = false
					break
			if not valido:
				break
			ultimo = sim.encerrar()

		if not valido:
			continue
		tentativas += 1
		if ultimo != null and ultimo.estado == E.VITORIA:
			vitorias += 1
		else:
			derrotas += 1

	return [vitorias, derrotas, tentativas]
