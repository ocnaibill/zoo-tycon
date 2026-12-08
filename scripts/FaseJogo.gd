class_name FaseJogo
extends Control
## Controlador único das três fases: traduz cliques em chamadas à Simulacao e
## estado em textos, sprites e animações. Nenhuma regra econômica mora aqui.

const CENA_MENU := "res://scenes/menu_inicial.tscn"
const POSICOES_ARVORE: Array[Vector2] = [
	Vector2(0.436, 0.187),
	Vector2(0.812, 0.585),
	Vector2(0.637, 0.755),
	Vector2(0.230, 0.724),
]

## Usado pelos testes de interface: avança a sessão sem trocar a cena.
var nao_trocar_cena := false

var _sessao: Node
var P: ParametrosFase
var _sim: Simulacao
var _modal: Modal

var _selecionado := 0
var _arvore_selecionada := -1
var _fim := false
var _pausado := false
var _pronto := false

var _pontos: Array[PontoRecinto] = []
var _mapa: Control
var _camada_fx: Control
var _noite: ColorRect
var _saldo_mostrado := -2147483648 # nenhum saldo mostrado ainda
var _adiar_efeito_saldo := false
var _fluxo: FluxoVisitantes
var _titulo_fase: Label
var _rodada: Label
var _saldo: Label
var _previsao: Label
var _mensagem: Label
var _bem_estar_texto: Label
var _titulo_cuidados: Label
var _objetivo: RichTextLabel
var _info_ponto: RichTextLabel
var _botao_construir: Button
var _botao_ficha: Button
var _botao_encerrar: Button
var _plantar_ipe: Button
var _plantar_pequi: Button
var _acoes_arvore: VBoxContainer
var _lista_cuidados: VBoxContainer
var _separador_cuidados: HSeparator
var _barra_bem_estar: ProgressBar
## Por cuidado: { rotulo: Label, barra: ProgressBar, botao: Button }
var _linhas := {}
var _pontos_arvore: Array[PontoArvore] = []


func _ready() -> void:
	TemaUI.aplicar(self)
	_sessao = SessaoPartida

	if not _sessao.em_partida:
		_sessao.iniciar_nova_partida()
	P = _sessao.parametros_atuais()
	_sim = _sessao.criar_simulacao()

	_modal = %Modal
	_titulo_fase = %TituloFase
	_rodada = %Rodada
	_saldo = %Saldo
	_previsao = %Previsao
	_mensagem = %Mensagem
	_objetivo = %Objetivo
	_info_ponto = %InfoPonto
	_botao_construir = %BotaoConstruir
	_botao_ficha = %BotaoFicha
	_botao_encerrar = %BotaoEncerrar
	_barra_bem_estar = %BarraBemEstar
	_bem_estar_texto = %BemEstarTexto
	_titulo_cuidados = %TituloCuidados
	_acoes_arvore = %AcoesArvore
	_lista_cuidados = %ListaCuidados
	_separador_cuidados = %SeparadorCuidados
	_plantar_ipe = %PlantarIpe
	_plantar_pequi = %PlantarPequi
	_mapa = %Mapa
	_fluxo = %Visitantes

	_pontos = [%Ponto1, %Ponto2, %Ponto3]
	for i in _pontos.size():
		_pontos[i].pressed.connect(_selecionar_recinto.bind(i))

	_criar_linhas_de_cuidado()
	_criar_pontos_de_arvore()
	_criar_camadas_visuais()

	_botao_construir.pressed.connect(_construir)
	_botao_ficha.pressed.connect(_abrir_ficha_atual)
	_botao_encerrar.pressed.connect(_encerrar_rodada)
	_plantar_ipe.pressed.connect(func() -> void: _plantar(P.arvore1))
	_plantar_pequi.pressed.connect(func() -> void: _plantar(P.arvore2))
	(%BotaoMenu as Button).pressed.connect(_abrir_pausa)
	_mapa.resized.connect(_atualizar_visitantes)

	_selecionado = _primeiro_recinto_selecionavel()
	_atualizar()
	_pronto = true
	_mostrar_instrucoes()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or _fim:
		return
	if _pausado:
		_fechar_pausa()
		return
	if _modal.visible:
		return
	_abrir_pausa()


func _primeiro_recinto_selecionavel() -> int:
	for i in _sim.recintos.size():
		if _sim.recintos[i].construido:
			return i
	return 0


func _recinto_selecionado() -> Recinto:
	return _sim.recintos[_selecionado] if _selecionado >= 0 and _selecionado < _sim.recintos.size() else null


# ---------- Montagem ----------

## Ambiente vivo do mapa, véu de noite entre rodadas e camada de efeitos (juice).
func _criar_camadas_visuais() -> void:
	var ambiente := AmbienteMapa.new()
	ambiente.name = "Ambiente"
	ambiente.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mapa.add_child(ambiente)
	_mapa.move_child(ambiente, 1) # logo acima do fundo, abaixo dos recintos

	_noite = ColorRect.new()
	_noite.name = "Noite"
	_noite.color = Color(0.06, 0.08, 0.22, 0.0)
	_noite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_noite.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mapa.add_child(_noite)

	# qualquer forma de fechar o aviso dispara as animações que esperavam por ele
	_modal.visibility_changed.connect(_ao_mudar_visibilidade_modal)

	_camada_fx = Control.new()
	_camada_fx.name = "CamadaFx"
	_camada_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_camada_fx)
	move_child(_camada_fx, _modal.get_index()) # efeitos abaixo do modal
	Juice.camada = _camada_fx


func _ao_mudar_visibilidade_modal() -> void:
	if _modal.visible:
		return
	for p in _pontos:
		p.animar_construcao()
	for p in _pontos_arvore:
		p.animar_plantio()


func _exit_tree() -> void:
	if Juice.camada == _camada_fx:
		Juice.camada = null


func _criar_linhas_de_cuidado() -> void:
	for c in Simulacao.TODOS:
		var linha := VBoxContainer.new()
		linha.add_theme_constant_override("separation", 2)
		var topo := HBoxContainer.new()
		var rotulo := Label.new()
		rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var botao := Button.new()
		botao.toggle_mode = true
		botao.custom_minimum_size = Vector2(150, 32)
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.add_theme_constant_override("icon_max_width", 24)
		var barra := ProgressBar.new()
		barra.min_value = 0
		barra.max_value = 100
		barra.show_percentage = false
		barra.custom_minimum_size = Vector2(0, 11)
		barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.pressed.connect(_alternar_cuidado.bind(c))
		topo.add_child(rotulo)
		topo.add_child(botao)
		linha.add_child(topo)
		linha.add_child(barra)
		_lista_cuidados.add_child(linha)
		_linhas[c] = { "rotulo": rotulo, "barra": barra, "botao": botao }

	_linhas[Simulacao.Cuidado.ALIMENTACAO].botao.icon = load("res://assets/art/icone_alimentacao.svg")
	_linhas[Simulacao.Cuidado.AGUA].botao.icon = load("res://assets/art/icone_agua.svg")
	_linhas[Simulacao.Cuidado.MANUTENCAO].botao.icon = load("res://assets/art/icone_manutencao.svg")


func _criar_pontos_de_arvore() -> void:
	var container: Control = %PontosArvore
	for i in POSICOES_ARVORE.size():
		var ponto := i + 1
		var p := PontoArvore.new()
		p.name = "Arvore%d" % ponto
		p.ponto = ponto
		p.anchor_left = POSICOES_ARVORE[i].x
		p.anchor_right = POSICOES_ARVORE[i].x
		p.anchor_top = POSICOES_ARVORE[i].y
		p.anchor_bottom = POSICOES_ARVORE[i].y
		p.offset_right = 94
		p.offset_bottom = 94
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.pressed.connect(_selecionar_arvore.bind(ponto))
		container.add_child(p)
		_pontos_arvore.append(p)


static func _pintar_barra(barra: ProgressBar, alerta: bool) -> void:
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.07, 0.10, 0.06)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = TemaUI.PERIGO if alerta else TemaUI.VERDE
	fundo.set_corner_radius_all(3)
	cheio.set_corner_radius_all(3)
	barra.add_theme_stylebox_override("background", fundo)
	barra.add_theme_stylebox_override("fill", cheio)


# ---------- Seleção ----------

func _selecionar_recinto(indice: int) -> void:
	_arvore_selecionada = -1
	_selecionado = indice
	_atualizar()


func _selecionar_arvore(ponto: int) -> void:
	_arvore_selecionada = ponto
	_selecionado = -1
	_atualizar()


# ---------- Ações do jogador ----------

func _construir() -> void:
	var r := _recinto_selecionado()
	if r == null:
		_dizer("Selecione um ponto do mapa para construir.", true)
		return
	var id := r.id
	if not _sim.construir(id):
		_dizer(_sim.motivo_sem_construir(id), true)
		return

	var especie := _sim.recinto(id).especie
	var nome := especie.nome if especie != null else "Animal"
	AudioManager.tocar_sfx("sfx_construir")
	_dizer("Recinto %d construído (−$%d). %s acolhido!" % [id, P.custo_recinto, nome])
	_atualizar()
	var ponto := _pontos[id - 1]
	_modal.mostrar(
		"Um novo hóspede!",
		("A equipe especializada trouxe um [b]%s[/b] resgatado ao refúgio.\n\n" % nome.to_lower()) +
		("Ele chegou com todas as necessidades em %d. A cada rodada elas caem; " % P.necessidade_inicial) +
		"escolha os cuidados do recinto (cobrados ao encerrar a rodada) e acompanhe o bem-estar.\n\n" +
		"[i]Dica: o bem-estar global é a média de todos os animais e influencia a visitação.[/i]",
		"Continuar", ponto.animar_construcao,
		"Ver ficha", _ver_ficha_do_novo_animal.bind(ponto, especie))


func _ver_ficha_do_novo_animal(ponto: PontoRecinto, especie: EspecieAnimal) -> void:
	ponto.animar_construcao()
	_mostrar_ficha_animal(especie)


func _alternar_cuidado(c: int) -> void:
	var r := _recinto_selecionado()
	if r == null or not r.construido:
		_dizer("Selecione um recinto construído para planejar cuidados.", true)
		return

	if not _sim.alternar(r.id, c):
		_dizer(_sim.motivo_sem_cuidar(r.id, c), true)
		_atualizar()
		return

	var planejado := _sim.planejado(r.id, c)
	AudioManager.tocar_sfx("sfx_confirmar" if planejado else "sfx_clique")
	var botao: Button = _linhas[c].botao
	Juice.punch(botao, 0.08)
	var animal: AnimalVivo = _pontos[_selecionado].animal if _selecionado >= 0 and _selecionado < _pontos.size() else null
	if planejado and animal != null and botao.icon != null:
		Juice.voar(botao.icon, Juice.centro(botao), animal.posicao_cabeca(), animal.reagir, 1.0)
	var nome_especie := r.especie.nome if r.especie != null else ""
	if planejado:
		_dizer("%s de %s planejada: −$%d no fim da rodada." % [Simulacao.nome_cuidado(c), nome_especie, _sim.custo(c)])
	else:
		_dizer("%s de %s cancelada." % [Simulacao.nome_cuidado(c), nome_especie])
	_atualizar()


func _plantar(arvore: EspecieArvore) -> void:
	if _arvore_selecionada < 0 or arvore == null:
		_dizer("Selecione um ponto de plantio vazio.", true)
		return

	var selecionado := _recinto_selecionado()
	var recinto_id := selecionado.id if selecionado != null else 1
	if not _sim.plantar(_arvore_selecionada, recinto_id, arvore):
		_dizer(_sim.motivo_sem_plantar(_arvore_selecionada, arvore), true)
		return

	AudioManager.tocar_sfx("sfx_plantar")
	var ponto := _arvore_selecionada
	_dizer("%s plantada (−$%d). +%d bem-estar e +%d visitantes." % [arvore.nome, arvore.custo, arvore.bonus_bem_estar, arvore.bonus_visitantes])
	_atualizar()
	_modal.mostrar(
		"Árvore nativa plantada",
		("O [b]%s[/b] já está no mapa.\n\n" % arvore.nome.to_lower()) +
		("Efeito: [b]+%d[/b] de bem-estar global e [b]+%d[/b] visitantes por rodada. " % [arvore.bonus_bem_estar, arvore.bonus_visitantes]) +
		"O efeito entra na previsão imediatamente e é confirmado no fim da rodada.\n\n" +
		"As árvores também rendem a ficha educativa da espécie.",
		"Continuar", _animar_plantio.bind(ponto),
		"Ver ficha", _ver_ficha_da_nova_arvore.bind(ponto, arvore))


func _ver_ficha_da_nova_arvore(ponto: int, arvore: EspecieArvore) -> void:
	_animar_plantio(ponto)
	_mostrar_ficha_arvore(arvore)


func _encerrar_rodada() -> void:
	if _fim or _sim.estado != Simulacao.EstadoFase.EM_ANDAMENTO:
		return
	var saldo_antes := _sim.saldo
	var r := _sim.encerrar()
	AudioManager.tocar_sfx("sfx_rodada")
	_adiar_efeito_saldo = true
	_atualizar()
	_adiar_efeito_saldo = false
	_anoitecer()
	var ultima := r.estado != Simulacao.EstadoFase.EM_ANDAMENTO
	if ultima:
		AudioManager.tocar_sfx("sfx_vitoria" if r.estado == Simulacao.EstadoFase.VITORIA else "sfx_falha")
	_modal.mostrar(
		"Rodada %d concluída" % r.rodada,
		_montar_resumo(r),
		"Ver resultado" if ultima else "Próxima rodada",
		_depois_do_resumo.bind(r, saldo_antes))


func _depois_do_resumo(r: ResumoRodada, saldo_antes: int) -> void:
	_amanhecer(r.visitantes, _sim.saldo - saldo_antes)
	if r.estado != Simulacao.EstadoFase.EM_ANDAMENTO:
		_mostrar_resultado(r)
	else:
		_dizer("Rodada %d começou. Planeje os cuidados e encerre quando quiser." % _sim.rodada)


# ---------- Atualização da interface ----------

func _atualizar() -> void:
	_titulo_fase.text = "Fase %d — %s" % [P.numero, P.nome]
	_rodada.text = "Rodada %d/%d" % [_sim.rodada, P.rodadas]
	_saldo.text = "Saldo: $%d" % _sim.saldo
	if _saldo_mostrado != -2147483648 and _saldo_mostrado != _sim.saldo and not _adiar_efeito_saldo:
		_efeito_saldo(_sim.saldo - _saldo_mostrado)
	_saldo_mostrado = _sim.saldo
	_saldo.add_theme_color_override("font_color", TemaUI.PERIGO if _sim.saldo < 0 else TemaUI.TEXTO)
	_previsao.text = \
		("Previsão: gastos $%d (operação $%d + cuidados $%d)" % [_sim.despesa_prevista(), _sim.despesa_recorrente(), _sim.despesa_cuidados()]) + \
		("  ·  receita $%d (%d visitantes)" % [_sim.receita_prevista(), _sim.visitantes_previstos()]) + \
		("  ·  saldo ao fim $%d" % _sim.saldo_previsto())
	_objetivo.text = _montar_objetivo()

	var r := _recinto_selecionado()
	var construido := r != null and r.construido
	if r == null:
		_titulo_cuidados.text = "Cuidados (selecione um recinto)"
	elif construido:
		_titulo_cuidados.text = "Cuidados — %s" % _nome_especie(r)
	else:
		_titulo_cuidados.text = "Cuidados — recinto %d (ainda não construído)" % r.id

	for c in Simulacao.TODOS:
		var rotulo: Label = _linhas[c].rotulo
		var barra: ProgressBar = _linhas[c].barra
		var botao: Button = _linhas[c].botao
		var atual := _sim.necessidade(r.id, c) if construido else 0
		var prevista := _sim.necessidade_prevista(r.id, c) if construido else 0
		var baixo := construido and prevista < P.necessidade_minima
		if construido:
			rotulo.text = "%s %d→%d%s" % [Simulacao.nome_cuidado(c), atual, prevista, " (baixo!)" if baixo else ""]
		else:
			rotulo.text = Simulacao.nome_cuidado(c)
		_animar_barra(barra, atual)
		_pintar_barra(barra, baixo)
		var planejado := construido and _sim.planejado(r.id, c)
		botao.set_pressed_no_signal(planejado)
		botao.text = ("Feito " if planejado else "Cuidar ") + "$%d" % _sim.custo(c)
		botao.disabled = _fim or not construido or not _sim.pode_alternar(r.id, c)
		if botao.disabled:
			botao.tooltip_text = _sim.motivo_sem_cuidar(r.id, c) if construido else "Construa o recinto para acolher o animal."
		else:
			botao.tooltip_text = ""

	_animar_barra(_barra_bem_estar, _sim.bem_estar())
	_pintar_barra(_barra_bem_estar, _sim.animais_acolhidos() > 0 and _sim.bem_estar_previsto() < P.meta_bem_estar)
	if _sim.animais_acolhidos() > 0:
		_bem_estar_texto.text = "Bem-estar global %d→%d (meta %d)" % [_sim.bem_estar(), _sim.bem_estar_previsto(), P.meta_bem_estar]
	else:
		_bem_estar_texto.text = "Bem-estar global (meta %d)" % P.meta_bem_estar

	for i in _pontos.size():
		var selecionado := i == _selecionado
		if i >= P.numero_recintos:
			_pontos[i].aplicar("Ponto %d" % (i + 1), "Disponível na fase %d" % (i + 1), PontoRecinto.EstadoPonto.BLOQUEADO, selecionado, null, 0)
			continue

		var recinto := _sim.recinto(i + 1)
		if recinto == null:
			continue
		if recinto.construido:
			_pontos[i].aplicar(
				recinto.especie.nome if recinto.especie != null else "Recinto %d" % recinto.id,
				"Recinto %d · bem-estar %d" % [recinto.id, _sim.bem_estar_recinto(recinto.id)],
				PontoRecinto.EstadoPonto.CONSTRUIDO, selecionado, recinto.especie, _sim.bem_estar_recinto(recinto.id))
		else:
			_pontos[i].aplicar(
				"Ponto %d" % recinto.id,
				"Livre para %s" % (recinto.especie.nome if recinto.especie != null else "o próximo animal"),
				PontoRecinto.EstadoPonto.LIVRE, selecionado, recinto.especie, 0)

	var mostrar_arvores := P.permite_arvores
	for ponto in _pontos_arvore:
		ponto.visible = mostrar_arvores
		if not mostrar_arvores:
			continue
		ponto.aplicar(_sim.arvore_no_ponto(ponto.ponto), _arvore_selecionada == ponto.ponto)
	if not mostrar_arvores:
		_arvore_selecionada = -1

	_atualizar_info_ponto()
	_botao_encerrar.disabled = _fim or _sim.estado != Simulacao.EstadoFase.EM_ANDAMENTO
	_atualizar_visitantes()


static func _nome_especie(r: Recinto) -> String:
	return r.especie.nome if r != null and r.especie != null else ""


func _atualizar_info_ponto() -> void:
	var modo_arvore := _arvore_selecionada >= 0
	_titulo_cuidados.visible = not modo_arvore
	_lista_cuidados.visible = not modo_arvore
	_separador_cuidados.visible = not modo_arvore

	if modo_arvore:
		_botao_construir.visible = false
		var arvore := _sim.arvore_no_ponto(_arvore_selecionada)
		if arvore != null:
			var e := arvore.especie
			_acoes_arvore.visible = false
			_info_ponto.text = \
				"[b]%s[/b]\n[i]%s[/i]\n" % [e.nome if e != null else "", e.nome_cientifico if e != null else ""] + \
				"+%d bem-estar · +%d visitantes.\n" % [e.bonus_bem_estar if e != null else 0, e.bonus_visitantes if e != null else 0] + \
				"Use o botão de ficha para conhecer a espécie."
			_botao_ficha.text = "Ficha: %s" % (e.nome if e != null else "")
			_botao_ficha.disabled = _fim
			return

		var ipe := P.arvore1
		var pequi := P.arvore2
		_acoes_arvore.visible = true
		_info_ponto.text = \
			"[b]Ponto de plantio %d[/b]\n" % _arvore_selecionada + \
			"Escolha uma espécie nativa. A árvore custa na hora e passa a valer nesta rodada.\n" + \
			"[b]Efeito por árvore:[/b] +%d bem-estar e +%d visitantes." % [
				ipe.bonus_bem_estar if ipe != null else 0, ipe.bonus_visitantes if ipe != null else 0]
		_plantar_ipe.text = "Ipê ($%d)" % (ipe.custo if ipe != null else 0)
		_plantar_pequi.text = "Pequi ($%d)" % (pequi.custo if pequi != null else 0)
		_plantar_ipe.disabled = _fim or not _sim.pode_plantar(_arvore_selecionada, ipe)
		_plantar_pequi.disabled = _fim or not _sim.pode_plantar(_arvore_selecionada, pequi)
		_plantar_ipe.tooltip_text = _sim.motivo_sem_plantar(_arvore_selecionada, ipe) if _plantar_ipe.disabled else ""
		_plantar_pequi.tooltip_text = _sim.motivo_sem_plantar(_arvore_selecionada, pequi) if _plantar_pequi.disabled else ""
		_botao_ficha.text = "Ficha da árvore"
		_botao_ficha.disabled = true
		return

	_acoes_arvore.visible = false
	_botao_construir.visible = true
	var r := _recinto_selecionado()
	if r == null:
		_info_ponto.text = "Selecione um ponto do mapa para construir."
		_botao_construir.disabled = true
		_botao_ficha.text = "Ficha: %s" % (P.animal.nome if P.animal != null else "")
		_botao_ficha.disabled = _fim
		return

	if r.construido:
		_info_ponto.text = \
			"[b]Recinto %d: %s[/b]\n" % [r.id, _nome_especie(r)] + \
			"[i]%s[/i]\n" % (r.especie.nome_cientifico if r.especie != null else "") + \
			"Bem-estar %d · operação $%d/rodada.\n" % [_sim.bem_estar_recinto(r.id), P.operacao_por_recinto] + \
			"Os cuidados planejados aparecem no painel abaixo."
		_botao_construir.disabled = true
		_botao_construir.text = "Recinto construído"
		_botao_ficha.text = "Ficha: %s" % _nome_especie(r)
		_botao_ficha.disabled = _fim
		return

	var pode := _sim.pode_construir(r.id)
	_info_ponto.text = \
		"[b]Ponto %d — recinto livre[/b]\n" % r.id + \
		"Compatível com o %s.\n" % _nome_especie(r).to_lower() + \
		"Custo: $%d + operação $%d por rodada." % [P.custo_recinto, P.operacao_por_recinto]
	if not pode:
		_info_ponto.text += "\n[b]Bloqueado:[/b] saldo insuficiente para construir."
	_botao_construir.disabled = _fim or not pode
	_botao_construir.text = "Construir recinto ($%d)" % P.custo_recinto
	_botao_ficha.text = "Ficha: %s" % _nome_especie(r)
	_botao_ficha.disabled = _fim


static func _marca(ok: bool) -> String:
	return "[color=#8fbf6f]cumprido[/color]" if ok else "[color=#e8b34a]pendente[/color]"


func _montar_objetivo() -> String:
	var animais_ok := _sim.animais_acolhidos() >= P.animais_minimos
	var bem_ok := _sim.animais_acolhidos() > 0 and _sim.bem_estar() >= P.meta_bem_estar
	var reserva_ok := _sim.saldo >= P.reserva_minima
	var arvores_ok := _sim.arvores_plantadas() >= P.arvores_minimas

	var arvores: String
	if P.arvores_minimas > 0:
		arvores = "Árvores: %d/%d — %s" % [_sim.arvores_plantadas(), P.arvores_minimas, _marca(arvores_ok)]
	elif P.permite_arvores:
		arvores = "Arborização opcional nesta fase"
	else:
		arvores = "Sem arborização nesta fase"

	return \
		"[b]Objetivo:[/b] ao fim da rodada %d, acolher %s, " % [P.rodadas, Simulacao.texto_animais(P.animais_minimos)] + \
		"bem-estar ≥ %d, cada necessidade ≥ %d e saldo ≥ $%d.\n" % [P.meta_bem_estar, P.necessidade_minima, P.reserva_minima] + \
		"Animais: %d/%d — %s   ·   " % [_sim.animais_acolhidos(), P.animais_minimos, _marca(animais_ok)] + \
		"Bem-estar: %d/%d — %s\n" % [_sim.bem_estar(), P.meta_bem_estar, _marca(bem_ok)] + \
		"Reserva: $%d/$%d — %s   ·   %s" % [_sim.saldo, P.reserva_minima, _marca(reserva_ok), arvores]


func _atualizar_visitantes() -> void:
	if _mapa == null:
		return
	var destinos: Array[Vector2] = []
	var bem_estar: Array[int] = []
	var trilha := _mapa.size.y * 0.61
	for i in mini(_pontos.size(), _sim.recintos.size()):
		var r := _sim.recintos[i]
		if not r.construido:
			continue
		var p := _pontos[i]
		var centro_y := p.position.y + p.size.y / 2.0
		var borda := p.position.y + p.size.y if centro_y < trilha else p.position.y
		destinos.append(Vector2(p.position.x + p.size.x / 2.0, borda))
		bem_estar.append(_sim.bem_estar_recinto(r.id))
	_fluxo.configurar(destinos, trilha, bem_estar)
	_fluxo.definir_visitantes(_sim.visitantes_previstos())


func _dizer(texto: String, erro := false) -> void:
	_mensagem.text = texto
	_mensagem.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62) if erro else TemaUI.TEXTO)
	var t := create_tween()
	t.tween_property(_mensagem, "modulate", Color.WHITE, 0.55)


# ---------- Efeitos (juice) ----------

func _animar_plantio(ponto: int) -> void:
	for p in _pontos_arvore:
		if p.ponto == ponto:
			p.animar_plantio()


static func _animar_barra(barra: ProgressBar, valor: float) -> void:
	if is_equal_approx(barra.value, valor):
		return
	barra.create_tween().tween_property(barra, "value", valor, 0.35) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _efeito_saldo(delta: int) -> void:
	Juice.punch(_saldo, 0.22)
	var cor := TemaUI.VERDE if delta >= 0 else TemaUI.PERIGO
	_saldo.modulate = Color(cor.r * 1.4, cor.g * 1.4, cor.b * 1.4)
	_saldo.create_tween().tween_property(_saldo, "modulate", Color.WHITE, 0.6)
	var texto := "+$%d" % delta if delta >= 0 else "−$%d" % -delta
	Juice.texto_flutuante(texto, Juice.centro(_saldo) + Vector2(0, 46.0), cor.lightened(0.2))


## Fim de rodada: o mapa escurece (a noite passa enquanto o resumo é lido).
func _anoitecer() -> void:
	_noite.create_tween().tween_property(_noite, "color:a", 0.5, 0.6).set_trans(Tween.TRANS_SINE)


## Amanhece e a receita dos visitantes voa, moeda a moeda, até o saldo.
func _amanhecer(visitantes: int, delta_saldo: int) -> void:
	_noite.create_tween().tween_property(_noite, "color:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	@warning_ignore("integer_division")
	var moedas := clampi(visitantes / 10, 3 if visitantes > 0 else 0, 3 if Preferencias.reduzir_movimento() else 12)
	var destino := Juice.centro(_saldo)
	var textura := Juice.tex("moeda")
	var origem_mapa := _mapa.get_global_transform_with_canvas()
	var rng := RandomNumberGenerator.new()
	for i in moedas:
		var origem := origem_mapa * Vector2(rng.randf_range(0.1, 0.9) * _mapa.size.x, _mapa.size.y * 0.61)
		var ultima := i == moedas - 1
		Juice.voar(textura, origem, destino, _moeda_chegou.bind(ultima, delta_saldo), 2.5, 0.7, 0.25 + i * 0.07)
	if moedas == 0 and delta_saldo != 0:
		_efeito_saldo(delta_saldo)


func _moeda_chegou(ultima: bool, delta_saldo: int) -> void:
	AudioManager.tocar_sfx("sfx_clique")
	Juice.punch(_saldo, 0.12)
	if ultima:
		_efeito_saldo(delta_saldo)


# ---------- Janelas ----------

func _mostrar_instrucoes() -> void:
	var extra: String
	match P.numero:
		1:
			extra = "Nesta fase, construa o primeiro recinto e cuide do lobo-guará."
		2:
			extra = "Agora o refúgio recebe um tamanduá-bandeira. Você também pode plantar árvores nativas para melhorar o bem-estar e a visitação."
		_:
			extra = "O tatu-canastra chega ao refúgio. Além de cuidar dos três animais, plante pelo menos duas árvores nativas para fechar o corredor ecológico."

	var arvores := " e %d árvores" % P.arvores_minimas if P.arvores_minimas > 0 else ""
	var objetivo := "%s, bem-estar ≥ %d, cada necessidade ≥ %d, saldo ≥ $%d%s." % [
		Simulacao.texto_animais(P.animais_minimos), P.meta_bem_estar, P.necessidade_minima, P.reserva_minima, arvores]

	if P.numero > 1:
		# As fases 2 e 3 não repetem o tutorial: mostram só o novo desafio e o objetivo.
		_modal.mostrar(
			"Fase %d — %s" % [P.numero, P.nome],
			"%s\n\n[b]Objetivo:[/b] %s" % [extra, objetivo],
			"Continuar", Callable(), null, Callable(), true)
		return

	_modal.mostrar(
		"Refúgio do Cerrado — Fase 1",
		"Você administra um refúgio para animais resgatados do Cerrado. %s\n\n" % extra +
		"[b]Como jogar[/b]\n" +
		"•  Clique em um ponto do mapa e construa o recinto para acolher o animal.\n" +
		"•  Selecione um recinto construído e marque os cuidados da rodada. Eles custam dinheiro e são cobrados ao encerrar.\n" +
		"•  Os visitantes pagam ingresso e aumentam com o bem-estar e com árvores nativas.\n" +
		"•  A previsão mostra gastos, receita e saldo antes de você decidir.\n" +
		"•  Use o botão de ficha para consultar a espécie e as fontes.\n\n" +
		"[b]Objetivo:[/b] %s" % objetivo +
		"\n\n[i]Atalhos: Esc pausa; Tab navega pelos botões.[/i]",
		"Começar")


func _abrir_ficha_atual() -> void:
	if _arvore_selecionada >= 0:
		var arvore := _sim.arvore_no_ponto(_arvore_selecionada)
		if arvore == null or arvore.especie == null:
			_dizer("Selecione uma árvore plantada para abrir a ficha.", true)
			return
		_mostrar_ficha_arvore(arvore.especie)
		return

	var r := _recinto_selecionado()
	_mostrar_ficha_animal(r.especie if r != null and r.especie != null else P.animal)


func _mostrar_ficha_animal(especie: EspecieAnimal) -> void:
	if especie == null:
		_dizer("A ficha desta espécie ainda não está disponível.", true)
		return
	_modal.mostrar(
		"Ficha: %s" % especie.nome,
		_montar_ficha(especie.nome, especie.nome_cientifico, especie.ficha, especie.fontes),
		"Fechar")


func _mostrar_ficha_arvore(arvore: EspecieArvore) -> void:
	if arvore == null:
		_dizer("A ficha desta árvore ainda não está disponível.", true)
		return
	_modal.mostrar(
		"Ficha: %s" % arvore.nome,
		_montar_ficha(arvore.nome, arvore.nome_cientifico, arvore.ficha, arvore.fontes),
		"Fechar")


static func _montar_ficha(nome: String, cientifico: String, ficha: String, fontes: String) -> String:
	var sb := "[b]%s[/b]\n" % nome
	if not cientifico.strip_edges().is_empty():
		sb += "[i]%s[/i]\n\n" % cientifico
	if not ficha.strip_edges().is_empty():
		sb += ficha + "\n\n"
	if not fontes.strip_edges().is_empty():
		sb += "[b]Fontes[/b]\n" + _linkificar_fontes(fontes) + "\n\n"
	sb += "[i]Conteúdo educativo do protótipo. Consulte as fontes para detalhes e atualizações.[/i]"
	return sb


static func _linkificar_fontes(fontes: String) -> String:
	var sb := ""
	for linha_original in fontes.split("\n"):
		var linha := linha_original.strip_edges()
		if linha.is_empty():
			continue
		var inicio := linha.findn("http")
		if inicio < 0:
			sb += "•  %s\n" % linha
			continue
		var url := linha.substr(inicio).strip_edges()
		var prefixo := linha.substr(0, inicio).rstrip(" :-—")
		sb += "•  %s: [url=%s]%s[/url]\n" % [prefixo, url, url]
	return sb


func _montar_resumo(r: ResumoRodada) -> String:
	var t := "[table=2]"
	var linhas := [
		["Saldo anterior", "$%d" % r.saldo_anterior],
		["+ Receita (%d visitantes × $%d)" % [r.visitantes, P.preco_ingresso], "$%d" % r.receita],
		["− Despesas recorrentes (operação)", "$%d" % r.despesas_recorrentes],
		["− Cuidados", "$%d" % r.despesas_cuidados],
		["− Investimentos", "$%d" % r.investimentos],
		["[b]= Saldo novo[/b]", "[b]$%d[/b]" % r.saldo_novo],
		["Bem-estar", "%d → %d" % [r.bem_estar_anterior, r.bem_estar_novo]],
		["Animais / árvores", "%d / %d" % [r.animais, r.arvores]],
	]
	for l in linhas:
		t += "[cell]%s[/cell][cell][right]%s[/right][/cell]" % l
	t += "[/table]\n\n[b]O que aconteceu:[/b]\n"
	for m in r.mensagens:
		t += "•  %s\n" % m
	return t


func _mostrar_resultado(r: ResumoRodada) -> void:
	_fim = true
	_atualizar()

	if r.estado == Simulacao.EstadoFase.VITORIA:
		var ultima := P.numero >= SessaoPartida.ULTIMA_FASE
		Juice.chuva_de_petalas(6.0 if ultima else 3.5)
		if ultima:
			_sessao.concluir_fase(_sim)
			_modal.mostrar(
				"Refúgio do Cerrado — conclusão",
				"Você acolheu os três animais, plantou árvores nativas e fechou a última fase com [b]$%d[/b] e bem-estar [b]%d[/b].\n\n" % [_sim.saldo, _sim.bem_estar()] +
				"[b]Resumo da partida[/b]\n" +
				"•  Animais acolhidos: %d\n" % _sim.animais_acolhidos() +
				"•  Árvores plantadas: %d\n" % _sim.arvores_plantadas() +
				"•  Saldo final: $%d\n" % _sim.saldo +
				"•  Bem-estar global: %d\n\n" % _sim.bem_estar() +
				"O jogo lembra que conservar o Cerrado é manter habitats, corredores ecológicos e uma comunidade cuidando da fauna e da flora. Obrigado por jogar!",
				"Jogar de novo", _jogar_de_novo,
				"Menu", _ir_para_menu)
			return

		var proxima: ParametrosFase = _sessao.carregar_parametros(P.numero + 1)
		_modal.mostrar(
			"Fase %d concluída!" % P.numero,
			"Você cumpriu os objetivos com [b]$%d[/b] e bem-estar [b]%d[/b].\n\n" % [_sim.saldo, _sim.bem_estar()] +
			"A próxima fase é [b]Fase %d — %s[/b], com o %s. " % [proxima.numero, proxima.nome, proxima.nome_animal_minusculo()] +
			"Você receberá um apoio de transição de [b]$%d[/b]; o saldo, os recintos e as árvores continuam com você. " % proxima.apoio_transicao +
			"As necessidades dos animais são avaliadas pela equipe veterinária e sobem para pelo menos " +
			"%d antes do novo desafio." % proxima.necessidade_minima_transicao,
			"Próxima fase", _proxima_fase,
			"Menu", _ir_para_menu)
		return

	var motivos := ""
	for m in r.motivos_falha:
		motivos += "•  %s\n" % m
	_modal.mostrar(
		"A fase não foi concluída",
		"Os objetivos não foram cumpridos:\n%s\n" % motivos +
		"Tente de novo: cuidados em dia aumentam o bem-estar, que também aumenta a receita de visitação. " +
		"O reinício restaura o estado inicial desta fase, sem perder as fases anteriores.",
		"Reiniciar fase", _reiniciar_fase,
		"Menu", _ir_para_menu)


func _jogar_de_novo() -> void:
	_sessao.iniciar_nova_partida()
	_recarregar_jogo()


func _proxima_fase() -> void:
	_sessao.concluir_fase(_sim)
	_recarregar_jogo()


func _reiniciar_fase() -> void:
	_sessao.reiniciar_fase()
	_recarregar_jogo()


func _abrir_pausa() -> void:
	if _fim:
		return
	_pausado = true
	var estado_som: String
	if AudioManager.mudo:
		estado_som = "Som silenciado."
	else:
		estado_som = "Volume da música %.1f e dos efeitos %.1f." % [AudioManager.volume_musica, AudioManager.volume_sfx]
	_modal.mostrar(
		"Pausa",
		"O jogo está pausado.\n\n%s\n\nOs volumes podem ser ajustados no menu inicial." % estado_som,
		"Continuar", func() -> void: _pausado = false,
		"Voltar ao menu", _ir_para_menu)


func _fechar_pausa() -> void:
	_pausado = false
	_modal.visible = false


func _recarregar_jogo() -> void:
	if nao_trocar_cena:
		return
	get_tree().reload_current_scene()


func _ir_para_menu() -> void:
	_sessao.encerrar_partida()
	get_tree().change_scene_to_file(CENA_MENU)
