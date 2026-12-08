class_name ArvorePlantada
extends RefCounted
## Árvore já plantada em um ponto do mapa.

var ponto: int
var recinto_id: int
var especie: EspecieArvore


func _init(ponto_mapa: int, id_recinto: int, especie_arvore: EspecieArvore) -> void:
	ponto = ponto_mapa
	recinto_id = id_recinto
	especie = especie_arvore


func clonar() -> ArvorePlantada:
	return ArvorePlantada.new(ponto, recinto_id, especie)
