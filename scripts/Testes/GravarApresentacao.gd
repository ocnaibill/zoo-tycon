extends Node
## Joga sozinho o menu, a Fase 1 inteira e trechos das Fases 2 e 3 para o vídeo de
## apresentação, com um cursor desenhado indo até cada botão. Feito para rodar com o
## Movie Maker do Godot (tempo fixo, sem travar). Use video/scripts/preparar_midia.sh,
## que cria um override.cfg temporário para gravar em 1920x1080 com boa qualidade.
##
## Grava em --marcas um JSON com o início e o fim (em segundos) de cada momento, que o
## projeto Remotion em video/ usa para recortar os trechos. A música do jogo fica muda
## na gravação (o vídeo coloca a trilha inteira por cima); os efeitos sonoros ficam.

const ESPERA_CURSOR := 0.55

var _tempo := 0.0
var _marcas := {}
var _aberta := ""
var _cursor: Cursor
var _saida_marcas := ""


func _process(delta: float) -> void:
	_tempo += delta


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--marcas="):
			_saida_marcas = arg.trim_prefix("--marcas=")
	_preparar_audio()
	if Preferencias.reduzir_movimento():
		push_warning("\"Reduzir movimento\" está ligado: o vídeo sai com menos animação.")

	var camada := CanvasLayer.new()
	camada.layer = 128
	add_child(camada)
	_cursor = Cursor.new()
	camada.add_child(_cursor)
	_cursor.position = Vector2(980, 600)

	SessaoPartida.iniciar_nova_partida()
	await _menu()
	await _fase_1()
	await _fase_2()
	await _fase_3()
	_fechar_marca()
	_salvar_marcas()
	get_tree().quit()


# ------------------------------------------------------------ roteiro

func _menu() -> void:
	var menu := (load("res://scenes/menu_inicial.tscn") as PackedScene).instantiate() as Control
	add_child(menu)
	var sair := _achar_botao(menu, "Sair") # no navegador o botão não existe
	if sair != null:
		sair.hide()
	_marca("menu")
	await _esperar(2.5)
	var botao := _achar_botao(menu, "Começar")
	await _mover_para(botao)
	await _clique()
	AudioManager.tocar_sfx("sfx_clique")
	await _esperar(0.3)
	menu.queue_free()


func _fase_1() -> void:
	var p1: ParametrosFase = SessaoPartida.parametros_atuais()
	var f := await _abrir_fase()
	_marca("f1_instrucoes")
	await _esperar(4.0)
	await _clicar_modal(f, "BotaoA")

	_marca("f1_construir")
	await _esperar(0.6)
	await _clicar(f.get_node("%Ponto1"))
	await _esperar(1.2)
	await _clicar(f.get_node("%BotaoConstruir"))
	await _esperar(2.5)
	_marca("f1_ficha")
	await _clicar_modal(f, "BotaoB") # "Ver ficha": anima a construção e abre a ficha
	await _esperar(5.0)
	await _clicar_modal(f, "BotaoA")
	_marca("f1_animal")
	await _esperar(3.0)

	# rodada 1: alimentação + água
	_marca("f1_cuidados")
	await _clicar(f.get_node("%Ponto1"))
	await _cuidado(f, Simulacao.Cuidado.ALIMENTACAO)
	await _cuidado(f, Simulacao.Cuidado.AGUA)
	await _esperar(1.5)
	_marca("f1_noite")
	await _clicar(f.get_node("%BotaoEncerrar"))
	await _esperar(4.5)
	await _clicar_modal(f, "BotaoA")
	_marca("f1_amanhecer")
	await _esperar(4.5)

	# rodada 2: os três cuidados
	_marca("f1_rodada2")
	await _clicar(f.get_node("%Ponto1"))
	await _cuidado(f, Simulacao.Cuidado.ALIMENTACAO)
	await _cuidado(f, Simulacao.Cuidado.AGUA)
	await _cuidado(f, Simulacao.Cuidado.MANUTENCAO)
	await _esperar(0.8)
	await _clicar(f.get_node("%BotaoEncerrar"))
	await _esperar(2.5)
	await _clicar_modal(f, "BotaoA")
	await _esperar(2.5)

	# rodada 3: alimentação + água, e a vitória
	_marca("f1_rodada3")
	await _clicar(f.get_node("%Ponto1"))
	await _cuidado(f, Simulacao.Cuidado.ALIMENTACAO)
	await _cuidado(f, Simulacao.Cuidado.AGUA)
	await _esperar(0.8)
	await _clicar(f.get_node("%BotaoEncerrar"))
	await _esperar(2.5)
	_marca("f1_vitoria")
	await _clicar_modal(f, "BotaoA") # "Ver resultado"
	await _esperar(6.0)
	# "Próxima fase": conclui a fase na sessão (nao_trocar_cena evita recarregar)
	await _clicar_modal(f, "BotaoA")
	_fechar_marca()
	f.queue_free()
	await _quadros(2)
	assert(SessaoPartida.parametros_atuais().numero == p1.numero + 1)


func _fase_2() -> void:
	var p2: ParametrosFase = SessaoPartida.parametros_atuais()
	var f := await _abrir_fase()
	_marca("f2_instrucoes")
	await _esperar(3.5)
	await _clicar_modal(f, "BotaoA")
	_marca("f2_tamandua")
	await _clicar(f.get_node("%Ponto2"))
	await _esperar(0.8)
	await _clicar(f.get_node("%BotaoConstruir"))
	await _esperar(1.5)
	await _clicar_modal(f, "BotaoA")
	await _esperar(3.0)
	await _cuidado(f, Simulacao.Cuidado.ALIMENTACAO)
	await _cuidado(f, Simulacao.Cuidado.AGUA)
	await _esperar(2.5)
	_fechar_marca()
	f.queue_free()
	await _quadros(2)

	# conclui a fase 2 com o plano canônico (o mesmo do teste de captura)
	var sim2: Simulacao = SessaoPartida.criar_simulacao()
	sim2.construir(2)
	var plano2 := [[2, 4], [5, 3], [7, 3]]
	for r in range(1, p2.rodadas + 1):
		_aplicar(sim2, 1, plano2[r - 1][0])
		_aplicar(sim2, 2, plano2[r - 1][1])
		sim2.encerrar()
	SessaoPartida.concluir_fase(sim2)


func _fase_3() -> void:
	var f := await _abrir_fase()
	_marca("f3_instrucoes")
	await _esperar(3.5)
	await _clicar_modal(f, "BotaoA")
	_marca("f3_tatu")
	await _clicar(f.get_node("%Ponto3"))
	await _esperar(0.8)
	await _clicar(f.get_node("%BotaoConstruir"))
	await _esperar(1.5)
	await _clicar_modal(f, "BotaoA")
	await _esperar(3.0)
	_marca("f3_arvores")
	await _clicar(f.get_node("%PontosArvore").get_child(0))
	await _clicar(f.get_node("%PlantarIpe"))
	await _esperar(1.2)
	await _clicar_modal(f, "BotaoA")
	await _esperar(1.5)
	await _clicar(f.get_node("%PontosArvore").get_child(1))
	await _clicar(f.get_node("%PlantarPequi"))
	await _esperar(1.2)
	await _clicar_modal(f, "BotaoA")
	await _esperar(2.5)
	_marca("f3_noite")
	for i in 3:
		await _clicar(f.get_node("%" + ("Ponto%d" % (i + 1))))
		await _cuidado(f, Simulacao.Cuidado.ALIMENTACAO)
		await _cuidado(f, Simulacao.Cuidado.AGUA)
	await _esperar(0.6)
	await _clicar(f.get_node("%BotaoEncerrar"))
	await _esperar(3.0)
	await _clicar_modal(f, "BotaoA")
	_marca("f3_amanhecer")
	_cursor.hide()
	await _esperar(6.0)


# ------------------------------------------------------------ ações

func _abrir_fase() -> FaseJogo:
	var fase := (load("res://scenes/fase_1.tscn") as PackedScene).instantiate() as FaseJogo
	fase.nao_trocar_cena = true
	add_child(fase)
	move_child(fase, 0) # o cursor (CanvasLayer) continua por cima
	await _quadros(3)
	return fase


func _clicar(alvo: Control) -> void:
	await _mover_para(alvo)
	await _clique()
	(alvo as BaseButton).pressed.emit()
	await _esperar(0.25)


func _clicar_modal(f: Node, nome: String) -> void:
	var botao := (f.get_node("%Modal") as Modal).get_node("%" + nome) as Button
	await _clicar(botao)


func _cuidado(f: Node, c: int) -> void:
	var botao := f.get_node("%ListaCuidados").get_child(c).get_child(0).get_child(1) as Button
	await _clicar(botao)


func _mover_para(alvo: Control) -> void:
	_cursor.show()
	var destino := alvo.get_global_transform_with_canvas() * (alvo.size / 2.0)
	var t := _cursor.create_tween()
	t.tween_property(_cursor, "position", destino, ESPERA_CURSOR) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	await _esperar(0.12)


func _clique() -> void:
	_cursor.clicar()
	await _esperar(0.08)


func _achar_botao(raiz: Node, comeca_com: String) -> Button:
	for n in raiz.find_children("*", "Button", true, false):
		if (n as Button).text.begins_with(comeca_com):
			return n
	return null


# ------------------------------------------------------------ apoio

func _preparar_audio() -> void:
	# sem gravar em user://config.cfg: só o estado do AudioServer desta execução
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(0.8))


func _marca(nome: String) -> void:
	_fechar_marca()
	_aberta = nome
	_marcas[nome] = [snappedf(_tempo, 0.001), -1.0]
	print("marca %s @ %.2fs" % [nome, _tempo])


func _fechar_marca() -> void:
	if _aberta != "":
		_marcas[_aberta][1] = snappedf(_tempo, 0.001)
		_aberta = ""


func _salvar_marcas() -> void:
	var json := JSON.stringify({"duracao": snappedf(_tempo, 0.001), "marcas": _marcas}, "  ")
	if _saida_marcas == "":
		print(json)
		return
	var arq := FileAccess.open(_saida_marcas, FileAccess.WRITE)
	arq.store_string(json)
	print("marcas em " + _saida_marcas)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


static func _aplicar(sim: Simulacao, recinto_id: int, mascara: int) -> void:
	for c in Simulacao.TODOS:
		if (mascara & (1 << c)) != 0:
			sim.alternar(recinto_id, c)


## Seta de mouse desenhada, com um anel que pulsa no clique.
class Cursor extends Control:
	var _anel := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 100

	func clicar() -> void:
		var t := create_tween()
		t.tween_method(func(v: float) -> void: _anel = v; queue_redraw(), 1.0, 0.0, 0.45)
		var e := create_tween()
		e.tween_property(self, "scale", Vector2.ONE * 0.85, 0.07)
		e.tween_property(self, "scale", Vector2.ONE, 0.12)

	func _draw() -> void:
		if _anel > 0.0:
			draw_circle(Vector2.ZERO, 26.0 * (1.0 - _anel) + 6.0, Color(1, 0.85, 0.35, _anel * 0.8), false, 3.0)
		var seta := PackedVector2Array([
			Vector2(0, 0), Vector2(0, 22), Vector2(5.5, 17), Vector2(9.5, 26),
			Vector2(13, 24.5), Vector2(9, 16), Vector2(16, 16)])
		var sombra := PackedVector2Array()
		for p in seta:
			sombra.append(p + Vector2(1.5, 2))
		draw_colored_polygon(sombra, Color(0, 0, 0, 0.35))
		draw_colored_polygon(seta, Color.WHITE)
		seta.append(seta[0])
		draw_polyline(seta, Color(0.08, 0.1, 0.07), 1.6, true)
