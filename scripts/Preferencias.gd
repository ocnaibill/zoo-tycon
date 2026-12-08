class_name Preferencias
extends RefCounted
## Preferências de acessibilidade persistidas em user://config.cfg (seção "acessibilidade").
## "Reduzir movimento" desliga tremores, partículas abundantes e balanços contínuos.

const CAMINHO_CONFIG := "user://config.cfg"

static var _carregado := false
static var _reduzir_movimento := false


static func reduzir_movimento() -> bool:
	_carregar()
	return _reduzir_movimento


static func definir_reduzir_movimento(valor: bool) -> void:
	_carregar()
	_reduzir_movimento = valor
	var cfg := ConfigFile.new()
	cfg.load(CAMINHO_CONFIG)
	cfg.set_value("acessibilidade", "reduzir_movimento", valor)
	cfg.save(CAMINHO_CONFIG)


static func _carregar() -> void:
	if _carregado:
		return
	_carregado = true
	var cfg := ConfigFile.new()
	if cfg.load(CAMINHO_CONFIG) == OK:
		_reduzir_movimento = bool(cfg.get_value("acessibilidade", "reduzir_movimento", false))
