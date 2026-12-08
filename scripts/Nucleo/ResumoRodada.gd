class_name ResumoRodada
extends RefCounted
## O que aconteceu ao encerrar uma rodada (números e mensagens do resumo).

var rodada := 0
var saldo_anterior := 0
var receita := 0
var visitantes := 0
var despesas_recorrentes := 0
var despesas_cuidados := 0
var investimentos := 0
var saldo_novo := 0
var bem_estar_anterior := 0
var bem_estar_novo := 0
var animais := 0
var arvores := 0
var mensagens: Array[String] = []
var estado := Simulacao.EstadoFase.EM_ANDAMENTO
var motivos_falha: Array[String] = []
