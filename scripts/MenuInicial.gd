extends Control

const CENA_JOGO := "res://scenes/fase_1.tscn"

@onready var _slider_musica: HSlider = %SliderMusica
@onready var _slider_sfx: HSlider = %SliderSfx
@onready var _valor_musica: Label = %ValorMusica
@onready var _valor_sfx: Label = %ValorSfx
@onready var _mudo: CheckBox = %Mudo


func _ready() -> void:
	TemaUI.aplicar(self)

	_slider_musica.value = AudioManager.volume_musica
	_slider_sfx.value = AudioManager.volume_sfx
	_mudo.button_pressed = AudioManager.mudo
	_atualizar_rotulos()

	_slider_musica.value_changed.connect(_ao_mudar_musica)
	_slider_sfx.value_changed.connect(_ao_mudar_sfx)
	_mudo.toggled.connect(AudioManager.definir_mudo)

	var reduzir: CheckBox = %ReduzirMovimento
	reduzir.button_pressed = Preferencias.reduzir_movimento()
	reduzir.toggled.connect(Preferencias.definir_reduzir_movimento)

	var jogar: Button = %BotaoJogar
	var sair: Button = %BotaoSair
	jogar.pressed.connect(_ao_jogar)
	sair.pressed.connect(_ao_sair)
	# no navegador não existe "sair do jogo": o botão só fecharia a aba em branco
	sair.visible = not OS.has_feature("web")
	jogar.grab_focus()


func _ao_mudar_musica(valor: float) -> void:
	AudioManager.definir_volume_musica(valor)
	_atualizar_rotulos()


func _ao_mudar_sfx(valor: float) -> void:
	AudioManager.definir_volume_sfx(valor)
	_atualizar_rotulos()


func _atualizar_rotulos() -> void:
	_valor_musica.text = "%d%%" % roundi(_slider_musica.value * 100)
	_valor_sfx.text = "%d%%" % roundi(_slider_sfx.value * 100)


func _ao_jogar() -> void:
	AudioManager.tocar_sfx("sfx_confirmar")
	SessaoPartida.iniciar_nova_partida()
	if not ResourceLoader.exists(CENA_JOGO):
		print("Cena de jogo ainda não existe.")
		return
	get_tree().change_scene_to_file(CENA_JOGO)


func _ao_sair() -> void:
	AudioManager.tocar_sfx("sfx_clique")
	get_tree().quit()
