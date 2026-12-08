class_name EspecieArvore
extends Resource
## Dados fixos de uma espécie de árvore do Cerrado: ficha, custo de plantio
## e efeito sobre o bem-estar e a visitação.

@export var nome: String = ""
@export var nome_cientifico: String = ""
@export_multiline var ficha: String = ""
@export_multiline var fontes: String = ""
@export var sprite_path: String = ""
@export var custo: int = 120
@export var bonus_bem_estar: int = 2
@export var bonus_visitantes: int = 3


func carregar_sprite() -> Texture2D:
	if sprite_path.strip_edges().is_empty() or not ResourceLoader.exists(sprite_path):
		return null
	return load(sprite_path) as Texture2D
