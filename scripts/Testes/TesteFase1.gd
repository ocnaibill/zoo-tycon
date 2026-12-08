extends Node
## Joga a fase 1 pela interface (cliques simulados) e confere os números e os textos.
## Rode: godot --headless --path . res://scenes/testes/teste_fase_1.tscn

var _falhas := 0


func _ready() -> void:
	await _vitoria()
	await _derrota()
	await _bloqueio()
	await _pausa()
	print("RESULTADO: OK" if _falhas == 0 else "RESULTADO: %d FALHA(S)" % _falhas)
	get_tree().quit(0 if _falhas == 0 else 1)


func _confere(cond: bool, msg: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + msg)
	if not cond:
		_falhas += 1


func _nova() -> FaseJogo:
	SessaoPartida.iniciar_nova_partida()
	return await _abrir()


func _abrir() -> FaseJogo:
	var fase := (load("res://scenes/fase_1.tscn") as PackedScene).instantiate() as FaseJogo
	fase.nao_trocar_cena = true
	add_child(fase)
	await get_tree().process_frame
	return fase


static func _clica(n: Node, nome: String) -> void:
	n.get_node("%" + nome).pressed.emit()


static func _texto(n: Node, nome: String) -> String:
	return (n.get_node("%" + nome) as Label).text


static func _botao(n: Node, nome: String) -> Button:
	return n.get_node("%" + nome) as Button


static func _m(f: Node) -> Modal:
	return f.get_node("%Modal") as Modal


static func _titulo_modal(f: Node) -> String:
	return (_m(f).get_node("%Titulo") as Label).text


static func _corpo_modal(f: Node) -> String:
	return (_m(f).get_node("%Corpo") as RichTextLabel).text


static func _clica_modal(f: Node, botao := "BotaoA") -> void:
	_m(f).get_node("%" + botao).pressed.emit()


static func _botao_cuidado(f: Node, i: int) -> Button:
	return f.get_node("%ListaCuidados").get_child(i).get_child(0).get_child(1) as Button


static func _cuidado(f: Node, i: int) -> void:
	_botao_cuidado(f, i).pressed.emit()


static func _visitantes(f: Node) -> FluxoVisitantes:
	return f.get_node("%Visitantes") as FluxoVisitantes


func _vitoria() -> void:
	print("== Cenário 1: vitória pela interface")
	var f := await _nova()
	_confere(_m(f).visible and _titulo_modal(f).contains("Fase 1"), "instruções aparecem ao abrir a fase")
	_clica_modal(f)
	_confere(not _m(f).visible, "botão Começar fecha a janela")
	_confere(_texto(f, "Saldo") == "Saldo: $550", "saldo inicial 550 (%s)" % _texto(f, "Saldo"))
	_confere(not _botao(f, "BotaoConstruir").disabled, "ponto 1 livre já vem selecionado")
	_confere(not _botao(f, "BotaoFicha").disabled, "ficha do animal disponível antes de construir")

	_clica(f, "Ponto2")
	_confere(_botao(f, "BotaoConstruir").disabled, "ponto 2 não permite construir na fase 1")
	_clica(f, "Ponto1")
	_confere(not _botao(f, "BotaoConstruir").disabled, "ponto 1 livre permite construir")
	_clica(f, "BotaoConstruir")
	_confere(_texto(f, "Saldo") == "Saldo: $100", "construir cobra 450 na hora (%s)" % _texto(f, "Saldo"))
	_confere(_visitantes(f).em_cena() == 0, "sem visitantes antes de encerrar a rodada")
	_confere(_m(f).visible and _titulo_modal(f).contains("hóspede"), "animal acolhido por evento narrativo")
	_clica_modal(f)

	# Rodada 1: sobram 100; operação 20 + alimentação/água 55 cabem, manutenção (30) não.
	_cuidado(f, 0)
	_cuidado(f, 1)
	_confere(_botao_cuidado(f, 2).disabled, "manutenção bloqueada: não cabe no saldo")
	var previsto := _texto(f, "Previsao")
	print("  previsão: " + previsto)
	_confere(previsto.contains("visitantes"), "previsão mostra visitantes × ingresso")
	await get_tree().create_timer(1.6).timeout
	_confere(_visitantes(f).em_cena() > 0, "visitantes aparecem no mapa (%d)" % _visitantes(f).em_cena())
	_clica(f, "BotaoEncerrar")
	_confere(_m(f).visible and _titulo_modal(f).contains("Rodada 1"), "resumo da rodada 1 aparece")
	var corpo := _corpo_modal(f)
	_confere(corpo.contains("Saldo anterior") and corpo.contains("Receita") and corpo.contains("Cuidados"), "resumo mostra saldo, receita e cuidados")
	_confere(corpo.contains("visitantes"), "resumo mostra a conta de visitantes × ingresso")
	_confere(corpo.contains("Alimentação") and corpo.contains("Manutenção"), "resumo explica a causa de cada necessidade")
	_clica_modal(f)
	_confere(_texto(f, "Rodada") == "Rodada 2/3", "avançou para a rodada 2")

	_cuidado(f, 0)
	_cuidado(f, 1)
	_cuidado(f, 2)
	_clica(f, "BotaoEncerrar")
	_clica_modal(f)
	_cuidado(f, 0)
	_cuidado(f, 1)
	_clica(f, "BotaoEncerrar")
	_confere((_m(f).get_node("%BotaoA") as Button).text == "Ver resultado", "última rodada oferece o resultado")
	_clica_modal(f)
	_confere(_titulo_modal(f).contains("concluída"), "vitória exibida (%s)" % _titulo_modal(f))
	_confere(_botao(f, "BotaoEncerrar").disabled, "não dá para jogar depois do fim")
	f.queue_free()
	await get_tree().process_frame


func _derrota() -> void:
	print("== Cenário 2: derrota explica o motivo e permite reiniciar")
	var f := await _nova()
	_clica_modal(f)
	_clica(f, "Ponto1")
	_clica(f, "BotaoConstruir")
	_clica_modal(f)
	for i in 3:
		_clica(f, "BotaoEncerrar")
		_clica_modal(f)
	_confere(_titulo_modal(f).contains("não foi concluída"), "falha exibida (%s)" % _titulo_modal(f))
	var corpo := _corpo_modal(f)
	_confere(corpo.contains("Bem-estar") and corpo.contains("abaixo"), "falha lista os motivos")
	_confere((_m(f).get_node("%BotaoA") as Button).text == "Reiniciar fase", "botão de reiniciar presente")
	_clica_modal(f)
	await get_tree().process_frame
	_confere(SessaoPartida.saldo == 550 and SessaoPartida.fase_atual == 1, "reinício restaura o snapshot da fase")
	f.queue_free()
	await get_tree().process_frame

	f = await _abrir()
	_clica_modal(f)
	_confere(_texto(f, "Saldo") == "Saldo: $550", "nova cena começa com o saldo do snapshot")
	_confere(not _botao(f, "BotaoConstruir").disabled, "recinto volta a estar disponível")
	f.queue_free()
	await get_tree().process_frame


func _bloqueio() -> void:
	print("== Cenário 3: sem construir não há animal nem cuidados")
	var f := await _nova()
	_clica_modal(f)
	_confere(not _botao(f, "BotaoFicha").disabled, "ficha educativa disponível mesmo antes do recinto")
	_confere(_botao_cuidado(f, 0).disabled, "cuidados bloqueados sem animal")
	_clica(f, "BotaoFicha")
	_confere(_m(f).visible and _titulo_modal(f).contains("Ficha"), "ficha do animal abre")
	var ficha := _corpo_modal(f)
	_confere(ficha.contains("Chrysocyon") and ficha.contains("Fontes"), "ficha traz nome científico e fontes")
	_clica_modal(f)
	_clica(f, "Ponto2")
	_confere(_botao(f, "BotaoConstruir").disabled, "ponto bloqueado não constrói")
	f.queue_free()
	await get_tree().process_frame


func _pausa() -> void:
	print("== Cenário 4: Esc abre e fecha a pausa")
	var f := await _nova()
	_clica_modal(f)
	Input.parse_input_event(_acao_cancelar(true))
	await get_tree().process_frame
	_confere(_m(f).visible and _titulo_modal(f) == "Pausa", "Esc abre a pausa")
	Input.parse_input_event(_acao_cancelar(false))
	Input.parse_input_event(_acao_cancelar(true))
	await get_tree().process_frame
	_confere(not _m(f).visible, "Esc de novo fecha a pausa")
	f.queue_free()
	await get_tree().process_frame


static func _acao_cancelar(pressionado: bool) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = pressionado
	return e
