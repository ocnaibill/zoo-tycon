class_name TemaUI
extends RefCounted
## Tema visual único do jogo: fonte Atkinson Hyperlegible (SIL OFL), paleta do Cerrado,
## botões com foco visível e painéis consistentes. Aplicado na raiz de cada cena.

const FUNDO := Color(0.105, 0.145, 0.095)
const PAINEL := Color(0.145, 0.205, 0.135)
const PAINEL_CLARO := Color(0.19, 0.27, 0.17)
const TEXTO := Color(0.955, 0.925, 0.835)
const TEXTO_FRACO := Color(0.78, 0.82, 0.68)
const AMBAR := Color(0.86, 0.62, 0.22)
const AMBAR_CLARO := Color(0.98, 0.78, 0.38)
const VERDE := Color(0.48, 0.72, 0.38)
const PERIGO := Color(0.88, 0.39, 0.24)
const BORDA := Color(0.38, 0.48, 0.28)


static func aplicar(raiz: Control) -> void:
	var regular := load("res://assets/fonts/AtkinsonHyperlegible-Regular.ttf") as FontFile
	var negrito := load("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf") as FontFile
	if regular == null:
		return

	var tema := Theme.new()
	tema.default_font = regular
	tema.default_font_size = 16

	tema.set_font("font", "Button", negrito if negrito != null else regular)
	tema.set_font_size("font_size", "Button", 17)
	tema.set_color("font_color", "Button", TEXTO)
	tema.set_color("font_hover_color", "Button", Color.WHITE)
	tema.set_color("font_pressed_color", "Button", Color(0.12, 0.10, 0.06))
	tema.set_color("font_focus_color", "Button", Color.WHITE)
	tema.set_color("font_disabled_color", "Button", Color(0.55, 0.52, 0.46))
	tema.set_stylebox("normal", "Button", _estilo_botao(PAINEL_CLARO, BORDA, 2))
	tema.set_stylebox("hover", "Button", _estilo_botao(Color(0.27, 0.37, 0.23), AMBAR, 2))
	tema.set_stylebox("pressed", "Button", _estilo_botao(AMBAR, AMBAR_CLARO, 3))
	tema.set_stylebox("focus", "Button", _estilo_botao(Color(0.27, 0.37, 0.23), AMBAR_CLARO, 3))
	tema.set_stylebox("disabled", "Button", _estilo_botao(Color(0.18, 0.20, 0.17), Color(0.28, 0.30, 0.25), 1))

	tema.set_color("font_color", "Label", TEXTO)
	tema.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.35))
	tema.set_constant("shadow_offset_x", "Label", 1)
	tema.set_constant("shadow_offset_y", "Label", 1)

	tema.set_color("default_color", "RichTextLabel", TEXTO)
	tema.set_font("normal_font", "RichTextLabel", regular)
	if negrito != null:
		tema.set_font("bold_font", "RichTextLabel", negrito)
	tema.set_font_size("normal_font_size", "RichTextLabel", 16)
	tema.set_font_size("bold_font_size", "RichTextLabel", 16)
	tema.set_constant("line_separation", "RichTextLabel", 2)

	tema.set_stylebox("panel", "PanelContainer", _estilo_painel())
	tema.set_stylebox("panel", "Panel", _estilo_painel())

	tema.set_stylebox("background", "ProgressBar", _estilo_barra(Color(0.07, 0.10, 0.06), 4))
	tema.set_stylebox("fill", "ProgressBar", _estilo_barra(VERDE, 4))
	tema.set_color("font_color", "ProgressBar", TEXTO)

	var linha := StyleBoxLine.new()
	linha.color = BORDA
	linha.thickness = 1
	tema.set_stylebox("separator", "HSeparator", linha)

	tema.set_stylebox("panel", "PopupPanel", _estilo_painel())
	tema.set_stylebox("panel", "TooltipPanel", _estilo_painel())
	tema.set_color("font_color", "TooltipLabel", TEXTO)
	tema.set_stylebox("slider", "HSlider", _estilo_barra(Color(0.07, 0.10, 0.06), 5))
	tema.set_stylebox("grabber_area", "HSlider", _estilo_barra(AMBAR, 5))
	tema.set_stylebox("grabber_area_highlight", "HSlider", _estilo_barra(AMBAR_CLARO, 5))

	raiz.theme = tema


static func _estilo_painel() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(PAINEL, 0.96)
	s.border_color = BORDA
	s.content_margin_left = 12
	s.content_margin_top = 10
	s.content_margin_right = 12
	s.content_margin_bottom = 10
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s


static func _estilo_botao(fundo: Color, borda: Color, largura: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.content_margin_left = 12
	s.content_margin_top = 6
	s.content_margin_right = 12
	s.content_margin_bottom = 6
	s.set_border_width_all(largura)
	s.set_corner_radius_all(8)
	return s


static func _estilo_barra(cor: Color, raio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	return s
