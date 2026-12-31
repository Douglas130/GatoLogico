class_name MathChallenge
extends RefCounted
## Contas de aritmética para liberar a dica explicada.
##
## Dificuldade em três faixas bem separadas:
##   0 = Fácil   (um dígito / dezena simples, sem resultado negativo)
##   1 = Médio   (dois dígitos, tabuada e divisão exata)
##   2 = Avançado (multiplicação/divisão mais pesadas, subtração pode ficar negativa)
##
## A faixa servida combina o nivelamento adaptativo do jogador (que manda no
## piso e no teto) com a escalada por uso de dicas/revelações.

const MIN_BAND := 0
const MAX_BAND := 2
const BAND_NAMES := ["Fácil", "Médio", "Avançado"]

## Piso e teto de cada nível adaptativo do jogador:
##   Fácil (0):   nunca passa do Médio
##   Médio (1):   pode ver Fácil, Médio ou Avançado conforme o uso
##   Avançado (2): nunca recebe Fácil
const FLOORS := [0, 0, 1]
const CEILINGS := [1, 2, 2]

## Estágios de uso (pontos = usos no save + usos nesta partida):
##   1: até 2 pontos
##   2: 3 a 6 pontos
##   3: 7 a 11 pontos
##   4: 12 a 17 pontos
##   5: 18 pontos ou mais
const USAGE_STAGE_MAX_POINTS := [2, 6, 11, 17]

const SYMBOLS := {
	"add": "+",
	"sub": "−",
	"mul": "×",
	"div": "÷",
}
const NAMES := {
	"add": "adição",
	"sub": "subtração",
	"mul": "multiplicação",
	"div": "divisão",
}

static func band_name(band_value: int) -> String:
	return String(BAND_NAMES[clampi(band_value, MIN_BAND, MAX_BAND)])

static func points_for(total_uses: int, session_uses: int) -> int:
	return maxi(0, total_uses) + maxi(0, session_uses)

static func usage_stage(total_uses: int, session_uses: int) -> int:
	var points: int = points_for(total_uses, session_uses)
	if points <= int(USAGE_STAGE_MAX_POINTS[0]):
		return 1
	if points <= int(USAGE_STAGE_MAX_POINTS[1]):
		return 2
	if points <= int(USAGE_STAGE_MAX_POINTS[2]):
		return 3
	if points <= int(USAGE_STAGE_MAX_POINTS[3]):
		return 4
	return 5

## Ajuste de faixa trazido pela escalada de uso:
## estágio 1 puxa uma faixa para baixo; estágios 2 e 3 ficam no nível do
## jogador; estágios 4 e 5 puxam uma faixa para cima.
static func usage_offset(stage_value: int) -> int:
	if stage_value <= 1:
		return -1
	if stage_value <= 3:
		return 0
	return 1

## Faixa final da pergunta: o nivelamento adaptativo define piso e teto,
## e a escalada por uso só pode caminhar dentro deles.
static func combine_band(player_level: int, total_uses: int, session_uses: int) -> int:
	var level: int = clampi(player_level, 0, 2)
	var stage: int = usage_stage(total_uses, session_uses)
	var wanted: int = level + usage_offset(stage)
	var floor_band: int = int(FLOORS[level])
	var ceiling_band: int = int(CEILINGS[level])
	return clampi(wanted, floor_band, ceiling_band)

## Gera uma conta nova na faixa pedida. A divisão é sempre exata; a
## subtração só pode ficar negativa na faixa Avançada.
static func generate(band_value: int, rng: RandomNumberGenerator) -> Dictionary:
	var band: int = clampi(band_value, MIN_BAND, MAX_BAND)
	var op: String = String(["add", "sub", "mul", "div"][rng.randi_range(0, 3)])
	var left: int = 0
	var right: int = 0
	var answer: int = 0
	match op:
		"add":
			var range_add: Array = _add_range(band)
			left = rng.randi_range(int(range_add[0]), int(range_add[1]))
			right = rng.randi_range(int(range_add[2]), int(range_add[3]))
			answer = left + right
		"sub":
			var range_sub: Array = _sub_range(band)
			left = rng.randi_range(int(range_sub[0]), int(range_sub[1]))
			right = rng.randi_range(int(range_sub[2]), int(range_sub[3]))
			answer = left - right
		"mul":
			var range_mul: Array = _mul_range(band)
			left = rng.randi_range(int(range_mul[0]), int(range_mul[1]))
			right = rng.randi_range(int(range_mul[2]), int(range_mul[3]))
			answer = left * right
		"div":
			var range_div: Array = _div_range(band)
			# Escolhe primeiro o divisor e o quociente; o dividendo é o produto,
			# então a divisão é exata por construção.
			right = rng.randi_range(int(range_div[0]), int(range_div[1]))
			answer = rng.randi_range(int(range_div[2]), int(range_div[3]))
			left = right * answer
	return {
		"kind": "arithmetic",
		"band": band,
		"band_name": band_name(band),
		"operation": op,
		"symbol": String(SYMBOLS[op]),
		"left": left,
		"right": right,
		"answer": answer,
		"text": "Quanto é %d %s %d?" % [left, String(SYMBOLS[op]), right],
		"prompt": "%d %s %d = ?" % [left, String(SYMBOLS[op]), right],
	}

static func _add_range(band: int) -> Array:
	match band:
		0: return [1, 10, 1, 10]       # soma até 20
		1: return [10, 49, 10, 49]     # soma de dois dígitos
		_: return [125, 899, 125, 899]

static func _sub_range(band: int) -> Array:
	match band:
		0: return [5, 18, 1, 4]        # sempre positivo
		1: return [20, 99, 5, 19]      # sempre positivo
		_: return [20, 600, 100, 700]  # pode ficar negativo

static func _mul_range(band: int) -> Array:
	match band:
		0: return [1, 5, 1, 5]         # um dígito
		1: return [11, 25, 2, 9]       # dois dígitos por um dígito
		_: return [11, 29, 11, 29]     # dois dígitos por dois dígitos

static func _div_range(band: int) -> Array:
	# [divisor mínimo, divisor máximo, quociente mínimo, quociente máximo]
	match band:
		0: return [2, 5, 1, 5]         # divisor e quociente de um dígito
		1: return [3, 12, 3, 12]       # divisor e quociente de até dois dígitos
		_: return [11, 25, 12, 35]     # divisor de dois dígitos, quociente maior
