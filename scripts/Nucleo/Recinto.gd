class_name Recinto
extends RefCounted
## Estado de um recinto durante a fase atual.

var id: int
var especie: EspecieAnimal
var construido := false
## Uma necessidade por Simulacao.Cuidado (0 a 100).
var necessidades: Array[int] = [0, 0, 0]
## Cuidados planejados para a rodada (chave = Simulacao.Cuidado).
var planejados := {}


func _init(id_recinto: int, especie_animal: EspecieAnimal) -> void:
	id = id_recinto
	especie = especie_animal


func planejado(cuidado: int) -> bool:
	return planejados.has(cuidado)


func clonar() -> Recinto:
	var r := Recinto.new(id, especie)
	r.construido = construido
	r.necessidades = necessidades.duplicate()
	r.planejados = planejados.duplicate()
	return r
