class_name EspecieAnimal
extends Resource
## Dados fixos de uma espécie de animal: identificação, ficha educativa,
## fontes e o sprite usado no mapa.

@export var nome: String = ""
@export var nome_cientifico: String = ""
@export_multiline var ficha: String = ""
@export_multiline var fontes: String = ""
@export var sprite_path: String = ""
@export var cor: Color = Color(0.85, 0.45, 0.1)

## Folha (tira horizontal) do ciclo de andar, olhando para a esquerda.
@export var sprite_andar: String = ""
## Folha (tira horizontal) da animação parada, olhando para a esquerda.
@export var sprite_parado: String = ""
## Largura de cada quadro das folhas, em pixels.
@export var largura_quadro: int = 64
## Escala do sprite no mapa (define o tamanho relativo entre as espécies).
@export var escala_mapa: float = 2.0


func carregar_folha(caminho: String) -> Texture2D:
	if caminho.strip_edges().is_empty() or not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as Texture2D


func carregar_sprite() -> Texture2D:
	return carregar_folha(sprite_path)
