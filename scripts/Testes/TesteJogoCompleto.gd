extends Node
## Joga a partida inteira pela interface: fase 1, transição, fase 2, transição
## e fase 3 até a conclusão. Usa as sequências canônicas provadas no TesteNucleo.
## Rode: godot --headless --path . res://scenes/testes/teste_jogo_completo.tscn

var _falhas := 0


func _ready() -> void:
	SessaoPartida.iniciar_nova_partida()
	var f := await _abrir()

	print("== Fase 1: construir, cuidar e concluir")
	_clica_modal(f)
	_confere(_texto(f, "TituloFase").contains("Fase 1"), "fase 1 carregada")
	_clica(f, "Ponto1"); _clica(f, "BotaoConstruir"); _clica_modal(f)
	_cuidado(f, 0); _cuidado(f, 1)
	_clica(f, "BotaoEncerrar"); _clica_modal(f)
	_cuidado(f, 0); _cuidado(f, 1); _cuidado(f, 2)
	_clica(f, "BotaoEncerrar"); _clica_modal(f)
	_cuidado(f, 0); _cuidado(f, 1)
	_clica(f, "BotaoEncerrar")
	_clica_modal(f)
	_confere(_titulo_modal(f).contains("concluída"), "fase 1 concluída (%s)" % _titulo_modal(f))
	_confere(_texto(f, "Saldo") == "Saldo: $139", "saldo final da fase 1 (%s)" % _texto(f, "Saldo"))

	print("== Transição para a fase 2")
	_clica_modal(f)
	await get_tree().process_frame
	_confere(SessaoPartida.fase_atual == 2, "sessão avançou para a fase 2")
	f.queue_free()
	await get_tree().process_frame

	print("== Fase 2: segundo recinto e dois animais")
	f = await _abrir()
	_clica_modal(f)
	_confere(_texto(f, "TituloFase").contains("Fase 2"), "fase 2 carregada")
	_confere(_texto(f, "Saldo") == "Saldo: $539", "saldo herdado + apoio (%s)" % _texto(f, "Saldo"))
	_clica(f, "Ponto3")
	_confere(_botao(f, "BotaoConstruir").disabled, "terceiro ponto bloqueado na fase 2")
	_clica(f, "Ponto2"); _clica(f, "BotaoConstruir"); _clica_modal(f)

	# R1: recinto 1 recebe água; recinto 2 recebe manutenção.
	_clica(f, "Ponto1"); _cuidado(f, 1)
	_clica(f, "Ponto2"); _cuidado(f, 2)
	_clica(f, "BotaoEncerrar"); _clica_modal(f)
	# R2: recinto 1 alimentação + manutenção; recinto 2 alimentação + água.
	_clica(f, "Ponto1"); _cuidado(f, 0); _cuidado(f, 2)
	_clica(f, "Ponto2"); _cuidado(f, 0); _cuidado(f, 1)
	_clica(f, "BotaoEncerrar"); _clica_modal(f)
	# R3: recinto 1 com tudo; recinto 2 com alimentação + água.
	_clica(f, "Ponto1"); _cuidado(f, 0); _cuidado(f, 1); _cuidado(f, 2)
	_clica(f, "Ponto2"); _cuidado(f, 0); _cuidado(f, 1)
	_clica(f, "BotaoEncerrar")
	_clica_modal(f)
	_confere(_titulo_modal(f).contains("Fase 2 concluída"), "fase 2 concluída (%s)" % _titulo_modal(f))
	_confere(_texto(f, "Saldo") == "Saldo: $221", "saldo final da fase 2 (%s)" % _texto(f, "Saldo"))

	print("== Transição para a fase 3")
	_clica_modal(f)
	await get_tree().process_frame
	_confere(SessaoPartida.fase_atual == 3, "sessão avançou para a fase 3")
	f.queue_free()
	await get_tree().process_frame

	print("== Fase 3: terceiro recinto, duas árvores e conclusão")
	f = await _abrir()
	_clica_modal(f)
	_confere(_texto(f, "TituloFase").contains("Fase 3"), "fase 3 carregada")
	_confere(_texto(f, "Saldo") == "Saldo: $821", "saldo herdado + apoio (%s)" % _texto(f, "Saldo"))
	_clica(f, "Ponto3"); _clica(f, "BotaoConstruir"); _clica_modal(f)

	_clica_arvore(f, 0); _clica(f, "PlantarIpe"); _clica_modal(f)
	_clica_arvore(f, 1); _clica(f, "PlantarPequi"); _clica_modal(f)
	_confere(f.get_node("%PontosArvore").get_child_count() >= 2, "dois pontos de árvore disponíveis")
	_confere((f.get_node("%Objetivo") as RichTextLabel).text.contains("2"), "objetivo exige duas árvores")

	# R1: apenas o recinto 1 recebe alimentação + água.
	_clica(f, "Ponto1"); _cuidado(f, 0); _cuidado(f, 1)
	_clica(f, "BotaoEncerrar"); _clica_modal(f)
	# R2: recinto 1 manutenção; recinto 2 tudo; recinto 3 alimentação + água.
	_clica(f, "Ponto1"); _cuidado(f, 2)
	_clica(f, "Ponto2"); _cuidado(f, 0); _cuidado(f, 1); _cuidado(f, 2)
	_clica(f, "Ponto3"); _cuidado(f, 0); _cuidado(f, 1)
	_clica(f, "BotaoEncerrar"); _clica_modal(f)
	# R3: todos os cuidados em todos os recintos.
	for id in range(1, 4):
		_clica(f, "Ponto%d" % id)
		_cuidado(f, 0); _cuidado(f, 1); _cuidado(f, 2)
	_clica(f, "BotaoEncerrar")
	_clica_modal(f)
	_confere(_titulo_modal(f).contains("conclusão"), "conclusão exibida (%s)" % _titulo_modal(f))
	_confere(not SessaoPartida.em_partida, "partida encerrada após a última fase")
	_confere(_botao(f, "BotaoEncerrar").disabled, "não dá para jogar depois do fim")
	var corpo := (_m(f).get_node("%Corpo") as RichTextLabel).text
	_confere(corpo.contains("Saldo final") and corpo.contains("Bem-estar global"), "resumo final mostra saldo e bem-estar")

	f.queue_free()
	await get_tree().process_frame
	print("RESULTADO: OK" if _falhas == 0 else "RESULTADO: %d FALHA(S)" % _falhas)
	get_tree().quit(0 if _falhas == 0 else 1)


func _confere(cond: bool, msg: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + msg)
	if not cond:
		_falhas += 1


func _abrir() -> FaseJogo:
	var fase := (load("res://scenes/fase_1.tscn") as PackedScene).instantiate() as FaseJogo
	fase.nao_trocar_cena = true
	add_child(fase)
	await get_tree().process_frame
	return fase


static func _clica(n: Node, nome: String) -> void:
	n.get_node("%" + nome).pressed.emit()


static func _clica_arvore(n: Node, i: int) -> void:
	n.get_node("%PontosArvore").get_child(i).pressed.emit()


static func _texto(n: Node, nome: String) -> String:
	return (n.get_node("%" + nome) as Label).text


static func _botao(n: Node, nome: String) -> Button:
	return n.get_node("%" + nome) as Button


static func _m(f: Node) -> Modal:
	return f.get_node("%Modal") as Modal


static func _titulo_modal(f: Node) -> String:
	return (_m(f).get_node("%Titulo") as Label).text


static func _clica_modal(f: Node, botao := "BotaoA") -> void:
	_m(f).get_node("%" + botao).pressed.emit()


static func _cuidado(f: Node, i: int) -> void:
	(f.get_node("%ListaCuidados").get_child(i).get_child(0).get_child(1) as Button).pressed.emit()
