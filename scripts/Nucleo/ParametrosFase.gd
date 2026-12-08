class_name ParametrosFase
extends Resource
## Tabela central de parâmetros de uma fase. Os valores moram em data/*.tres
## (editáveis no Inspetor) e os padrões abaixo são os da fase 1.

@export_group("Fase")
@export var numero: int = 1
@export var nome: String = "Primeiro acolhimento"
@export var animal: EspecieAnimal
@export var rodadas: int = 3
@export var numero_recintos: int = 1
@export var animais_minimos: int = 1
@export var arvores_minimas: int = 0
@export var permite_arvores: bool = false
@export var apoio_transicao: int = 0
@export var necessidade_minima_transicao: int = 60

@export_group("Arborização")
@export var arvore1: EspecieArvore
@export var arvore2: EspecieArvore

@export_group("Economia")
@export var saldo_inicial: int = 550
@export var custo_recinto: int = 450
@export var operacao_por_recinto: int = 20
@export var preco_ingresso: int = 2
@export var visitantes_base: int = 20
@export var visitantes_por_ponto_bem_estar: float = 0.4

@export_group("Cuidados (custo por animal, por rodada)")
@export var custo_alimentacao: int = 40
@export var custo_agua: int = 15
@export var custo_manutencao: int = 30

@export_group("Necessidades (0 a 100)")
@export var necessidade_inicial: int = 70
@export var efeito_cuidado: int = 50
@export var queda_alimentacao: int = 25
@export var queda_agua: int = 25
@export var queda_manutencao: int = 15

@export_group("Objetivo")
@export var meta_bem_estar: int = 70
@export var necessidade_minima: int = 40
@export var reserva_minima: int = 0


func nome_animal() -> String:
	return animal.nome if animal != null else "animal"


func nome_animal_minusculo() -> String:
	return nome_animal().to_lower()
