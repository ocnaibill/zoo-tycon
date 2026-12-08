extends Node
## Gera capturas de tela do menu e das três fases em user://capturas.
## Precisa de renderização (não use --headless).

var _dir: String


func _ready() -> void:
	_dir = ProjectSettings.globalize_path("user://capturas")
	DirAccess.make_dir_recursive_absolute(_dir)
	SessaoPartida.iniciar_nova_partida()

	print("== Menu")
	var menu := (load("res://scenes/menu_inicial.tscn") as PackedScene).instantiate() as Control
	add_child(menu)
	await _frames(6)
	await _salvar("00_menu")

	menu.queue_free()
	await _frames(1)

	print("== Fase 1")
	var p1: ParametrosFase = SessaoPartida.parametros_atuais()
	var f := await _abrir_fase()
	await _salvar("01_fase1_instrucoes")
	_fecha_modal(f)
	_clica(f, "Ponto1")
	_clica(f, "BotaoConstruir")
	_fecha_modal(f)
	_cuidado(f, 0); _cuidado(f, 1)
	await _frames(4)
	await _salvar("02_fase1_cuidados")
	_clica(f, "BotaoEncerrar")
	await _frames(4)
	await _salvar("03_fase1_resumo")
	_fecha_modal(f)
	await get_tree().create_timer(1.1).timeout
	await _salvar("04_fase1_visitantes")

	get_window().size = Vector2i(1600, 900)
	await _frames(8)
	await _salvar("05_fase1_1600x900")
	get_window().size = Vector2i(1280, 720)
	await _frames(8)

	f.queue_free()
	await _frames(1)

	# Avança a sessão usando a sequência canônica, sem depender da interface.
	var sim1 := Simulacao.new(p1)
	for r in range(1, p1.rodadas + 1):
		if r == 1:
			sim1.construir()
		_aplicar(sim1, 1, 3 if r == 1 else (7 if r == 2 else 3))
		sim1.encerrar()
	SessaoPartida.concluir_fase(sim1)

	print("== Fase 2")
	var p2: ParametrosFase = SessaoPartida.parametros_atuais()
	f = await _abrir_fase()
	await _frames(4)
	await _salvar("08_fase2_instrucoes")
	_fecha_modal(f)
	_clica(f, "Ponto2"); _clica(f, "BotaoConstruir"); _fecha_modal(f)
	_clica(f, "Ponto1")
	await _frames(4)
	await _salvar("06_fase2_jogo")
	f.queue_free()
	await _frames(1)

	# Avança a fase 2 com o plano canônico.
	var sim2: Simulacao = SessaoPartida.criar_simulacao()
	sim2.construir(2)
	var plano2 := [[2, 4], [5, 3], [7, 3]]
	for r in range(1, p2.rodadas + 1):
		_aplicar(sim2, 1, plano2[r - 1][0])
		_aplicar(sim2, 2, plano2[r - 1][1])
		sim2.encerrar()
	SessaoPartida.concluir_fase(sim2)

	print("== Fase 3")
	f = await _abrir_fase()
	await _frames(4)
	await _salvar("10_fase3_instrucoes")
	_fecha_modal(f)
	_clica(f, "Ponto3"); _clica(f, "BotaoConstruir"); _fecha_modal(f)
	_clica_arvore(f, 0)
	await _frames(4)
	await _salvar("11_fase3_arvore_vazia")
	_clica(f, "PlantarIpe"); _fecha_modal(f)
	_clica_arvore(f, 1); _clica(f, "PlantarPequi"); _fecha_modal(f)
	_clica_arvore(f, 0)
	await _frames(4)
	await _salvar("09_fase3_arvore")
	_clica(f, "Ponto3")
	_cuidado(f, 0); _cuidado(f, 1)
	await _frames(4)
	await _salvar("07_fase3_jogo")
	# depois das animações (construção, animal entrando, árvores brotando)
	await get_tree().create_timer(2.5).timeout
	await _salvar("12_fase3_animado")
	_clica(f, "BotaoEncerrar")
	await _frames(30)
	await _salvar("13_fase3_noite")
	_fecha_modal(f)
	await get_tree().create_timer(0.6).timeout
	await _salvar("14_fase3_amanhecer_moedas")
	# demo: última rodada da última fase, com todos os cuidados em dia
	_clica(f, "BotaoEncerrar")
	_fecha_modal(f)
	for i in 3:
		_clica(f, "Ponto%d" % (i + 1))
		_cuidado(f, 0); _cuidado(f, 1); _cuidado(f, 2)
	_clica(f, "Ponto1")
	await get_tree().create_timer(4.0).timeout
	await _salvar("15_fase3_ultima_rodada")
	f.queue_free()
	await _frames(1)

	print("capturas em " + _dir)
	get_tree().quit()


func _abrir_fase() -> FaseJogo:
	var fase := (load("res://scenes/fase_1.tscn") as PackedScene).instantiate() as FaseJogo
	fase.nao_trocar_cena = true
	add_child(fase)
	await _frames(6)
	return fase


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [_dir, nome])
	print("captura: %s %s" % [nome, img.get_size()])


static func _aplicar(sim: Simulacao, recinto_id: int, mascara: int) -> void:
	for c in Simulacao.TODOS:
		if (mascara & (1 << c)) != 0:
			sim.alternar(recinto_id, c)


static func _clica(n: Node, nome: String) -> void:
	n.get_node("%" + nome).pressed.emit()


static func _clica_arvore(n: Node, i: int) -> void:
	n.get_node("%PontosArvore").get_child(i).pressed.emit()


static func _fecha_modal(n: Node) -> void:
	(n.get_node("%Modal") as Modal).get_node("%BotaoA").pressed.emit()


static func _cuidado(f: Node, i: int) -> void:
	(f.get_node("%ListaCuidados").get_child(i).get_child(0).get_child(1) as Button).pressed.emit()
