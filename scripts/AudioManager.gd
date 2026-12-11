extends Node
## Áudio centralizado (autoload AudioManager): buses Master/Music/SFX, volumes
## persistidos em user://config.cfg e sons originais sintetizados em assets/audio.

const CAMINHO_CONFIG := "user://config.cfg"
const CAMINHO_AUDIO := "res://assets/audio/"
const FAIXA_TEMA := "musica_noite"

var volume_sfx := 0.8
var volume_musica := 0.45
var mudo := false

var _sfx: Array[AudioStreamPlayer] = []
var _musica: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _proximo := 0
var _pronto := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_configurar_buses()
	_carregar_config()

	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_sfx.append(p)

	_musica = AudioStreamPlayer.new()
	_musica.bus = "Music"
	_musica.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_musica)
	_musica.finished.connect(_musica.play)
	_aplicar_volumes()
	_tocar_tema()
	_pronto = true


func _tocar_tema() -> void:
	if _musica == null:
		return
	# o loop vem da importação (musica_noite.wav.import, loop_mode=Forward): no
	# navegador o Godot toca "samples" pela Web Audio e ignora loop ajustado em código
	var faixa := load("%s%s.wav" % [CAMINHO_AUDIO, FAIXA_TEMA]) as AudioStream
	_musica.stream = faixa
	_musica.play()


func tocar_sfx(nome: String) -> void:
	if not _pronto:
		return
	var caminho := CAMINHO_AUDIO + nome + ".wav"
	if not ResourceLoader.exists(caminho):
		return
	var stream := load(caminho) as AudioStream
	if stream == null or _sfx.is_empty():
		return

	var player := _sfx[_proximo]
	_proximo = (_proximo + 1) % _sfx.size()
	player.stream = stream
	player.pitch_scale = _rng.randf_range(0.97, 1.03)
	player.play()


func definir_volume_sfx(valor: float) -> void:
	volume_sfx = clampf(valor, 0.0, 1.0)
	_aplicar_volumes()
	_salvar_config()


func definir_volume_musica(valor: float) -> void:
	volume_musica = clampf(valor, 0.0, 1.0)
	_aplicar_volumes()
	_salvar_config()


func definir_mudo(valor: bool) -> void:
	mudo = valor
	_aplicar_volumes()
	_salvar_config()


func _aplicar_volumes() -> void:
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, mudo)
	var sfx := AudioServer.get_bus_index("SFX")
	if sfx >= 0:
		AudioServer.set_bus_volume_db(sfx, -80.0 if volume_sfx <= 0.001 else linear_to_db(volume_sfx))
	var musica := AudioServer.get_bus_index("Music")
	if musica >= 0:
		AudioServer.set_bus_volume_db(musica, -80.0 if volume_musica <= 0.001 else linear_to_db(volume_musica))


## Os buses Music e SFX ficam em default_bus_layout.tres. Criá-los aqui em tempo
## de execução deixa o jogo mudo no navegador (o grafo da Web Audio fica com um
## ciclo Master -> bus -> Master), então isto é só uma rede de segurança.
func _configurar_buses() -> void:
	_garantir_bus("Music")
	_garantir_bus("SFX")


static func _garantir_bus(nome: String) -> void:
	if AudioServer.get_bus_index(nome) >= 0:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, nome)
	AudioServer.set_bus_send(idx, "Master")


func _carregar_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CAMINHO_CONFIG) != OK:
		return
	volume_sfx = float(cfg.get_value("audio", "sfx", volume_sfx))
	volume_musica = float(cfg.get_value("audio", "musica", volume_musica))
	mudo = bool(cfg.get_value("audio", "mudo", false))


func _salvar_config() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CAMINHO_CONFIG) # preserva outras seções (ex.: acessibilidade)
	cfg.set_value("audio", "sfx", volume_sfx)
	cfg.set_value("audio", "musica", volume_musica)
	cfg.set_value("audio", "mudo", mudo)
	cfg.save(CAMINHO_CONFIG)
