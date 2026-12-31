class_name QuestionBank
extends RefCounted
## Banco oficial de perguntas do Gato Lógico, carregado do arquivo
## data/banco-perguntas.json (300 perguntas: 5 unidades × 60, com
## 20 fáceis, 20 médias e 20 avançadas em cada unidade).
##
## O arquivo JSON é a fonte da verdade e fica fora do código; este script
## apenas converte os campos para o formato usado pela interface.

const DATA_PATH := "res://data/banco-perguntas.json"

const UNITS := [
	"numeros",
	"algebra",
	"geometria",
	"grandezas-medidas",
	"probabilidade-estatistica",
]
const UNIT_LABELS := {
	"numeros": "Números",
	"algebra": "Álgebra",
	"geometria": "Geometria",
	"grandezas-medidas": "Grandezas e medidas",
	"probabilidade-estatistica": "Probabilidade e estatística",
}
const DIFFICULTY_TO_BAND := {
	"facil": 0,
	"medio": 1,
	"avancado": 2,
}
const BAND_TO_DIFFICULTY := ["facil", "medio", "avancado"]

static var _cache: Array = []
static var _loaded: bool = false
static var _last_unit: String = ""

static func _load() -> Array:
	if _loaded:
		return _cache
	_loaded = true
	_cache.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("Banco de perguntas não encontrado: %s" % DATA_PATH)
		return _cache
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Banco de perguntas não pôde ser aberto: %s" % DATA_PATH)
		return _cache
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Array):
		push_error("Banco de perguntas com JSON inválido")
		return _cache
	var raw_list: Array = parsed
	for i in range(raw_list.size()):
		var raw_variant: Variant = raw_list[i]
		if typeof(raw_variant) != TYPE_DICTIONARY:
			continue
		var raw: Dictionary = raw_variant
		var difficulty: String = String(raw.get("dificuldade", "medio"))
		var unit: String = String(raw.get("unidade", ""))
		var band: int = int(DIFFICULTY_TO_BAND.get(difficulty, 1))
		var options_raw: Variant = raw.get("alternativas", [])
		var options: Array = []
		if options_raw is Array:
			for opt in options_raw:
				options.append(String(opt))
		var answer: int = int(raw.get("correta", 0))
		_cache.append({
			"id": "oficial_%03d" % (i + 1),
			"source_index": i,
			"band": band,
			"difficulty": difficulty,
			"unit": unit,
			"topic": String(UNIT_LABELS.get(unit, unit)),
			"text": String(raw.get("pergunta", "")),
			"options": options,
			"answer": answer,
			"explanation": String(raw.get("explicacao", "")),
		})
	return _cache

static func all_questions() -> Array:
	return _load()

static func for_band(band_value: int) -> Array:
	var band: int = clampi(band_value, 0, 2)
	var out: Array = []
	for item in _load():
		if int((item as Dictionary).get("band", -1)) == band:
			out.append(item)
	return out

static func count_for_band(band_value: int) -> int:
	return for_band(band_value).size()

static func count_for_unit(unit: String) -> int:
	var total := 0
	for item in _load():
		if String((item as Dictionary).get("unit", "")) == unit:
			total += 1
	return total

static func count_for_unit_band(unit: String, band_value: int) -> int:
	var band: int = clampi(band_value, 0, 2)
	var total := 0
	for item in _load():
		var q: Dictionary = item
		if String(q.get("unit", "")) == unit and int(q.get("band", -1)) == band:
			total += 1
	return total

## Escolhe uma pergunta da faixa evitando as últimas vistas e, quando possível,
## repetir a mesma unidade temática. `avoid_units` pode receber unidades
## recentes além da última global.
static func pick(band_value: int, recent_ids: Array, rng: RandomNumberGenerator, avoid_units: Array = []) -> Dictionary:
	var candidates: Array = for_band(band_value)
	if candidates.is_empty():
		candidates = _load().duplicate()
	var fresh: Array = []
	for item in candidates:
		var dict: Dictionary = item
		if not recent_ids.has(String(dict.get("id", ""))):
			fresh.append(dict)
	var pool: Array = fresh if not fresh.is_empty() else candidates
	var avoided_units: Array = avoid_units.duplicate()
	if _last_unit != "" and not avoided_units.has(_last_unit):
		avoided_units.append(_last_unit)
	var varied: Array = []
	for item in pool:
		var dict: Dictionary = item
		if not avoided_units.has(String(dict.get("unit", ""))):
			varied.append(dict)
	if not varied.is_empty():
		pool = varied
	var chosen: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	_last_unit = String(chosen.get("unit", ""))
	return chosen.duplicate(true)

## Conferência automática do banco oficial. Retorna um relatório com contagens
## e uma lista de erros (vazia quando tudo está válido).
static func validate() -> Dictionary:
	var questions: Array = _load()
	var errors: Array = []
	var unit_counts: Dictionary = {}
	var unit_band_counts: Dictionary = {}
	var ids := {}
	var texts := {}
	for unit in UNITS:
		unit_counts[unit] = 0
		for band in range(3):
			unit_band_counts["%s:%d" % [unit, band]] = 0
	for i in range(questions.size()):
		var q: Dictionary = questions[i]
		var qid: String = String(q.get("id", ""))
		var text: String = String(q.get("text", ""))
		var unit: String = String(q.get("unit", ""))
		var band: int = int(q.get("band", -1))
		var options: Array = q.get("options", [])
		var answer: int = int(q.get("answer", -1))
		if qid == "" or ids.has(qid):
			errors.append("id inválido/duplicado na posição %d" % i)
		ids[qid] = true
		if text == "" or texts.has(text):
			errors.append("pergunta vazia/duplicada na posição %d" % i)
		texts[text] = true
		if not UNITS.has(unit):
			errors.append("unidade inválida '%s' na pergunta %s" % [unit, qid])
		else:
			unit_counts[unit] = int(unit_counts[unit]) + 1
			var key := "%s:%d" % [unit, band]
			unit_band_counts[key] = int(unit_band_counts.get(key, 0)) + 1
		if band < 0 or band > 2:
			errors.append("dificuldade inválida em %s" % qid)
		if options.size() != 4:
			errors.append("pergunta %s não tem 4 alternativas" % qid)
		else:
			var seen := {}
			for opt in options:
				var s: String = String(opt)
				if s == "" or seen.has(s):
					errors.append("alternativa vazia/duplicada em %s" % qid)
				seen[s] = true
		if answer < 0 or answer > 3:
			errors.append("gabarito fora de 0-3 em %s" % qid)
		if String(q.get("explanation", "")) == "":
			errors.append("explicação ausente em %s" % qid)
	# Regras do banco oficial: 300 no total, 60/unidade e 20 por dificuldade.
	if questions.size() != 300:
		errors.append("total esperado 300, encontrado %d" % questions.size())
	for unit in UNITS:
		if int(unit_counts.get(unit, 0)) != 60:
			errors.append("unidade %s com %d perguntas (esperado 60)" % [unit, int(unit_counts.get(unit, 0))])
		for band in range(3):
			var key := "%s:%d" % [unit, band]
			if int(unit_band_counts.get(key, 0)) != 20:
				errors.append("%s/%s com %d (esperado 20)" % [unit, BAND_TO_DIFFICULTY[band], int(unit_band_counts.get(key, 0))])
	var band_counts := [count_for_band(0), count_for_band(1), count_for_band(2)]
	return {
		"total": questions.size(),
		"unit_counts": unit_counts,
		"unit_band_counts": unit_band_counts,
		"band_counts": band_counts,
		"errors": errors,
		"ok": errors.is_empty(),
	}
