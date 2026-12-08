class_name Modal
extends Control
## Janela modal reutilizável: instruções, resumos, fichas, pausa e resultado.

var _titulo: Label
var _corpo: RichTextLabel
var _rolagem: ScrollContainer
var _botao_a: Button
var _botao_b: Button
var _acao_a: Callable
var _acao_b: Callable


func _ready() -> void:
	_titulo = %Titulo
	_corpo = %Corpo
	_rolagem = $Centro/Painel/Margem/Caixa/Rolagem
	_botao_a = %BotaoA
	_botao_b = %BotaoB

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.10, 0.15, 0.095, 0.99)
	estilo.border_color = TemaUI.AMBAR
	estilo.content_margin_left = 0
	estilo.content_margin_top = 0
	estilo.content_margin_right = 0
	estilo.content_margin_bottom = 0
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.shadow_color = Color(0, 0, 0, 0.55)
	estilo.shadow_size = 18
	($Centro/Painel as PanelContainer).add_theme_stylebox_override("panel", estilo)

	_botao_a.pressed.connect(func() -> void: _fechar(_acao_a))
	_botao_b.pressed.connect(func() -> void: _fechar(_acao_b))
	_corpo.meta_clicked.connect(_abrir_link)
	_corpo.meta_underlined = true


func mostrar(titulo: String, corpo_bbcode: String, texto_a: String, acao_a := Callable(),
		texto_b: Variant = null, acao_b := Callable(), compacto := false) -> void:
	_titulo.text = titulo
	_corpo.text = corpo_bbcode
	if compacto:
		_rolagem.custom_minimum_size = Vector2(0, 120)
		_ajustar_altura_compacta.call_deferred()
	else:
		_rolagem.custom_minimum_size = Vector2(0, 330)
	($Centro/Painel as PanelContainer).custom_minimum_size = Vector2(580 if compacto else 700, 0)
	_botao_a.text = texto_a
	_acao_a = acao_a
	_botao_b.visible = texto_b != null
	_botao_b.text = "" if texto_b == null else str(texto_b)
	_acao_b = acao_b
	visible = true
	_rolagem.scroll_vertical = 0
	_botao_a.grab_focus()


func _ajustar_altura_compacta() -> void:
	var altura := clampf(_corpo.get_content_height() + 12, 100, 330)
	_rolagem.custom_minimum_size = Vector2(0, altura)


func _fechar(acao: Callable) -> void:
	visible = false
	if acao.is_valid():
		acao.call()


static func _abrir_link(meta: Variant) -> void:
	var url := str(meta)
	if url.begins_with("http://") or url.begins_with("https://"):
		OS.shell_open(url)
