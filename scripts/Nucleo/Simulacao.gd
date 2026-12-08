class_name Simulacao
extends RefCounted
## Regras de uma fase, sem nenhuma dependência de cena ou interface.
## Fórmula do GDD: saldo seguinte = saldo atual + receitas − despesas recorrentes − investimentos.
## Cuidados e operação são cobrados no fim da rodada e têm prioridade na previsão;
## o investimento (recinto ou árvore) sai na hora.

enum Cuidado { ALIMENTACAO = 0, AGUA = 1, MANUTENCAO = 2 }
enum EstadoFase { EM_ANDAMENTO, VITORIA, FALHA }

const TODOS: Array[int] = [Cuidado.ALIMENTACAO, Cuidado.AGUA, Cuidado.MANUTENCAO]

var p: ParametrosFase
var saldo: int
var rodada := 1
var estado := EstadoFase.EM_ANDAMENTO

var recintos: Array[Recinto] = []
var arvores: Array[ArvorePlantada] = []

var _saldo_inicio_rodada: int
var _investimentos_rodada := 0


## Sem `saldo_inicial`, a fase começa com o saldo inicial dos parâmetros.
func _init(parametros: ParametrosFase, saldo_inicial: Variant = null, recintos_base: Array = [], arvores_base: Array = []) -> void:
	p = parametros
	saldo = parametros.saldo_inicial if saldo_inicial == null else int(saldo_inicial)
	_saldo_inicio_rodada = saldo

	var ordenados := recintos_base.duplicate()
	ordenados.sort_custom(func(a: Recinto, b: Recinto) -> bool: return a.id < b.id)
	for r: Recinto in ordenados:
		recintos.append(r.clonar())
	for a: ArvorePlantada in arvores_base:
		arvores.append(a.clonar())

	var modelo := parametros.animal
	if modelo == null:
		modelo = EspecieAnimal.new()
		modelo.nome = "Animal"
	for id in range(1, maxi(1, parametros.numero_recintos) + 1):
		if recinto(id) != null:
			continue
		recintos.append(Recinto.new(id, modelo))


# ---------- utilidades ----------

## Média arredondada como o Math.Round do C# (empate vai para o par),
## para manter os mesmos números da versão original.
static func media_arredondada(soma: int, quantidade: int) -> int:
	if quantidade <= 0:
		return 0
	var q := floori(float(soma) / quantidade)
	var resto := soma - q * quantidade
	if resto * 2 > quantidade or (resto * 2 == quantidade and q % 2 != 0):
		q += 1
	return q


static func nome_cuidado(c: int) -> String:
	match c:
		Cuidado.ALIMENTACAO:
			return "Alimentação"
		Cuidado.AGUA:
			return "Água"
		_:
			return "Manutenção"


## Quantidade de animais com concordância: "1 animal" ou "2 animais".
static func texto_animais(quantidade: int) -> String:
	return "1 animal" if quantidade == 1 else "%d animais" % quantidade


# ---------- compatibilidade com a fase 1 / testes antigos ----------

func recinto_construido() -> bool:
	return recintos.size() > 0 and recintos[0].construido


func animal_acolhido() -> bool:
	return animais_acolhidos() > 0


func bem_estar() -> int:
	return bem_estar_global()


func bem_estar_previsto() -> int:
	return bem_estar_global_previsto()


# ---------- recintos ----------

func recinto(id: int) -> Recinto:
	for r in recintos:
		if r.id == id:
			return r
	return null


func recinto_por_indice(indice: int) -> Recinto:
	return recintos[indice] if indice >= 0 and indice < recintos.size() else null


func necessidade(recinto_id: int, c: int) -> int:
	var r := recinto(recinto_id)
	return 0 if r == null else r.necessidades[c]


func planejado(recinto_id: int, c: int) -> bool:
	var r := recinto(recinto_id)
	return r != null and r.construido and r.planejado(c)


func necessidade_prevista(recinto_id: int, c: int) -> int:
	var r := recinto(recinto_id)
	if r == null or not r.construido:
		return 0
	var atual := r.necessidades[c]
	var ganho := p.efeito_cuidado if r.planejado(c) else 0
	return clampi(clampi(atual + ganho, 0, 100) - _queda(c), 0, 100)


func bem_estar_recinto(recinto_id: int) -> int:
	var r := recinto(recinto_id)
	if r == null or not r.construido:
		return 0
	var soma := 0
	for v in r.necessidades:
		soma += v
	return media_arredondada(soma, r.necessidades.size())


func bem_estar_recinto_previsto(recinto_id: int) -> int:
	var r := recinto(recinto_id)
	if r == null or not r.construido:
		return 0
	var soma := 0
	for c in TODOS:
		soma += necessidade_prevista(recinto_id, c)
	return media_arredondada(soma, TODOS.size())


func animais_acolhidos() -> int:
	var n := 0
	for r in recintos:
		if r.construido:
			n += 1
	return n


## Bem-estar global: média de todas as necessidades + bônus das árvores, limitado a 100.
func bem_estar_global() -> int:
	return _calcular_bem_estar_global(false)


## Bem-estar se a rodada terminasse agora, com os cuidados planejados.
func bem_estar_global_previsto() -> int:
	return _calcular_bem_estar_global(true)


func _calcular_bem_estar_global(previsto: bool) -> int:
	var soma := 0
	var quantidade := 0
	for r in recintos:
		if not r.construido:
			continue
		for c in TODOS:
			soma += necessidade_prevista(r.id, c) if previsto else r.necessidades[c]
			quantidade += 1
	if quantidade == 0:
		return 0
	return clampi(media_arredondada(soma, quantidade) + bonus_arvores_bem_estar(), 0, 100)


# ---------- custos e receita ----------

func custo(c: int) -> int:
	match c:
		Cuidado.ALIMENTACAO:
			return p.custo_alimentacao
		Cuidado.AGUA:
			return p.custo_agua
		_:
			return p.custo_manutencao


func _queda(c: int) -> int:
	match c:
		Cuidado.ALIMENTACAO:
			return p.queda_alimentacao
		Cuidado.AGUA:
			return p.queda_agua
		_:
			return p.queda_manutencao


func despesa_recorrente() -> int:
	return animais_acolhidos() * p.operacao_por_recinto


func despesa_cuidados() -> int:
	var total := 0
	for r in recintos:
		if not r.construido:
			continue
		for c: int in r.planejados:
			total += custo(c)
	return total


func despesa_prevista() -> int:
	return despesa_recorrente() + despesa_cuidados()


func saldo_disponivel() -> int:
	return saldo - despesa_prevista()


func bonus_arvores_bem_estar() -> int:
	var total := 0
	for a in arvores:
		if a.especie != null:
			total += a.especie.bonus_bem_estar
	return mini(6, total)


func bonus_arvores_visitantes() -> int:
	var total := 0
	for a in arvores:
		if a.especie != null:
			total += a.especie.bonus_visitantes
	return total


func arvores_plantadas() -> int:
	return arvores.size()


## Visitantes: (base + bem-estar × fator) por animal + bônus das árvores.
func visitantes_para(bem_estar_atual: int) -> int:
	var animais := animais_acolhidos()
	if animais == 0:
		return 0
	var por_animal := p.visitantes_base + bem_estar_atual * p.visitantes_por_ponto_bem_estar
	return roundi(por_animal * animais) + bonus_arvores_visitantes()


func receita_para(bem_estar_atual: int) -> int:
	return visitantes_para(bem_estar_atual) * p.preco_ingresso


func receita_prevista() -> int:
	return receita_para(bem_estar_global_previsto())


func visitantes_previstos() -> int:
	return visitantes_para(bem_estar_global_previsto())


func saldo_previsto() -> int:
	return saldo - despesa_prevista() + receita_prevista()


# ---------- construir ----------

func pode_construir(recinto_id: int = 1) -> bool:
	var r := recinto(recinto_id)
	return estado == EstadoFase.EM_ANDAMENTO and r != null and not r.construido \
		and saldo_disponivel() - p.custo_recinto - p.operacao_por_recinto >= 0


func motivo_sem_construir(recinto_id: int = 1) -> String:
	var r := recinto(recinto_id)
	if r == null:
		return "Ponto inválido."
	if r.construido:
		return "O recinto já foi construído."
	if pode_construir(recinto_id):
		return ""
	return "Saldo insuficiente: o recinto custa $%d e a operação da rodada, $%d." % [p.custo_recinto, p.operacao_por_recinto]


func construir(recinto_id: int = 1) -> bool:
	if not pode_construir(recinto_id):
		return false
	var r := recinto(recinto_id)
	saldo -= p.custo_recinto
	_investimentos_rodada += p.custo_recinto
	r.construido = true
	for i in r.necessidades.size():
		r.necessidades[i] = p.necessidade_inicial
	return true


# ---------- cuidados ----------

func pode_alternar(recinto_id: int, c: int) -> bool:
	var r := recinto(recinto_id)
	if estado != EstadoFase.EM_ANDAMENTO or r == null or not r.construido:
		return false
	if r.planejado(c):
		return true
	return saldo_disponivel() - custo(c) >= 0


func motivo_sem_cuidar(recinto_id: int, c: int) -> String:
	var r := recinto(recinto_id)
	if r == null or not r.construido:
		return "Construa o recinto para acolher o animal."
	if pode_alternar(recinto_id, c):
		return ""
	return "Saldo insuficiente depois das despesas previstas ($%d)." % despesa_prevista()


func alternar(recinto_id: int, c: int) -> bool:
	if not pode_alternar(recinto_id, c):
		return false
	var r := recinto(recinto_id)
	if r.planejados.has(c):
		r.planejados.erase(c)
	else:
		r.planejados[c] = true
	return true


# ---------- árvores ----------

func arvore_no_ponto(ponto: int) -> ArvorePlantada:
	for a in arvores:
		if a.ponto == ponto:
			return a
	return null


func pode_plantar(ponto: int, arvore: EspecieArvore) -> bool:
	if estado != EstadoFase.EM_ANDAMENTO or not p.permite_arvores or arvore == null:
		return false
	if arvore_no_ponto(ponto) != null:
		return false
	return saldo_disponivel() - arvore.custo >= 0


func motivo_sem_plantar(ponto: int, arvore: EspecieArvore) -> String:
	if not p.permite_arvores:
		return "A arborização começa na fase 2."
	if arvore == null:
		return "Árvore inválida."
	if arvore_no_ponto(ponto) != null:
		return "Este ponto já tem uma árvore."
	if pode_plantar(ponto, arvore):
		return ""
	return "Saldo insuficiente: a árvore custa $%d." % arvore.custo


func plantar(ponto: int, recinto_id: int, arvore: EspecieArvore) -> bool:
	if not pode_plantar(ponto, arvore):
		return false
	saldo -= arvore.custo
	_investimentos_rodada += arvore.custo
	arvores.append(ArvorePlantada.new(ponto, recinto_id, arvore))
	return true


# ---------- encerrar rodada ----------

func encerrar() -> ResumoRodada:
	var r := ResumoRodada.new()
	r.rodada = rodada
	r.saldo_anterior = _saldo_inicio_rodada
	r.investimentos = _investimentos_rodada
	r.despesas_recorrentes = despesa_recorrente()
	r.despesas_cuidados = despesa_cuidados()
	r.bem_estar_anterior = bem_estar_global()
	r.animais = animais_acolhidos()
	r.arvores = arvores_plantadas()

	if _investimentos_rodada > 0:
		r.mensagens.append("Investimentos da rodada: $%d (recintos e árvores)." % _investimentos_rodada)

	if animais_acolhidos() == 0:
		r.mensagens.append("Nenhum animal acolhido: construa um recinto para começar.")

	for recinto_atual in recintos:
		if not recinto_atual.construido:
			continue
		var nome_animal := recinto_atual.especie.nome if recinto_atual.especie != null else "Animal"
		for c in TODOS:
			var antes := recinto_atual.necessidades[c]
			var ganho := p.efeito_cuidado if recinto_atual.planejado(c) else 0
			var depois := clampi(antes + ganho, 0, 100)
			var final := clampi(depois - _queda(c), 0, 100)
			recinto_atual.necessidades[c] = final
			if recinto_atual.planejado(c):
				r.mensagens.append("%s · %s: cuidado feito (+%d), o dia passa (−%d) → %d." % [nome_animal, nome_cuidado(c), depois - antes, depois - final, final])
			else:
				r.mensagens.append("%s · %s: sem cuidado, o dia passa (−%d) → %d." % [nome_animal, nome_cuidado(c), antes - final, final])
		recinto_atual.planejados.clear()

	r.bem_estar_novo = bem_estar_global()
	r.visitantes = visitantes_para(r.bem_estar_novo)
	r.receita = r.visitantes * p.preco_ingresso

	if animais_acolhidos() > 0:
		var bonus := ""
		if bonus_arvores_visitantes() > 0:
			bonus = " + %d de bônus das árvores" % bonus_arvores_visitantes()
		r.mensagens.append(
			("Visitação: (%d base + bem-estar %d × %s) × %s%s = %d visitantes × $%d = $%d." % [
				p.visitantes_base, r.bem_estar_novo, "%.1f" % p.visitantes_por_ponto_bem_estar,
				texto_animais(animais_acolhidos()), bonus, r.visitantes, p.preco_ingresso, r.receita]))
	else:
		r.mensagens.append("Sem animal acolhido, não há visitação nem receita.")

	saldo = saldo + r.receita - r.despesas_recorrentes - r.despesas_cuidados
	r.saldo_novo = saldo

	_investimentos_rodada = 0

	if rodada >= p.rodadas:
		_avaliar_fim(r)
	else:
		rodada += 1
		_saldo_inicio_rodada = saldo
	r.estado = estado
	return r


func _avaliar_fim(r: ResumoRodada) -> void:
	var animais := animais_acolhidos()
	if animais < p.animais_minimos:
		r.motivos_falha.append("Animais acolhidos: %d, abaixo do exigido (%d)." % [animais, p.animais_minimos])
	if animais > 0 and bem_estar_global() < p.meta_bem_estar:
		r.motivos_falha.append("Bem-estar %d, abaixo da meta de %d." % [bem_estar_global(), p.meta_bem_estar])
	for recinto_atual in recintos:
		if not recinto_atual.construido:
			continue
		for c in TODOS:
			if recinto_atual.necessidades[c] < p.necessidade_minima:
				var nome_animal := recinto_atual.especie.nome if recinto_atual.especie != null else "Animal"
				r.motivos_falha.append("%s · %s ficou em %d, abaixo do mínimo de %d." % [nome_animal, nome_cuidado(c), recinto_atual.necessidades[c], p.necessidade_minima])
	if saldo < p.reserva_minima:
		r.motivos_falha.append("Saldo $%d, abaixo da reserva mínima de $%d." % [saldo, p.reserva_minima])
	if arvores_plantadas() < p.arvores_minimas:
		r.motivos_falha.append("Árvores plantadas: %d, abaixo do exigido (%d)." % [arvores_plantadas(), p.arvores_minimas])

	estado = EstadoFase.VITORIA if r.motivos_falha.is_empty() else EstadoFase.FALHA


func clonar_recintos() -> Array[Recinto]:
	var lista: Array[Recinto] = []
	for r in recintos:
		lista.append(r.clonar())
	return lista


func clonar_arvores() -> Array[ArvorePlantada]:
	var lista: Array[ArvorePlantada] = []
	for a in arvores:
		lista.append(a.clonar())
	return lista
