class_name DailyChallenge
extends RefCounted
## Desafio diário: um tabuleiro determinístico por data.
## A mesma data gera sempre o mesmo tabuleiro (seed derivada de AAAA-MM-DD),
## e o gerador só aceita tabuleiro com solução única confirmada pelo solver.

const UNLOCK_LEVEL := 10
const BOARD_SIZE := 6

static func today_key() -> String:
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	return key_from_datetime(dt)

static func key_from_datetime(dt: Dictionary) -> String:
	var year: int = int(dt.get("year", 1970))
	var month: int = int(dt.get("month", 1))
	var day: int = int(dt.get("day", 1))
	return "%04d-%02d-%02d" % [year, month, day]

static func valid_key(key: String) -> bool:
	if key.length() != 10 or key[4] != "-" or key[7] != "-":
		return false
	var parts: PackedStringArray = key.split("-")
	if parts.size() != 3:
		return false
	var y: int = int(parts[0])
	var m: int = int(parts[1])
	var d: int = int(parts[2])
	return y >= 2024 and y <= 2100 and m >= 1 and m <= 12 and d >= 1 and d <= 31

static func seed_for_key(key: String) -> int:
	if not valid_key(key):
		return 20240101
	var digits: String = key.replace("-", "")
	var base: int = int(digits)
	# Mistura simples para espalhar seeds de datas consecutivas.
	var mixed: int = base * 2654435761
	return absi(mixed) % 2000000000 + 1

## Gera (ou recupera) o tabuleiro da data. Retorna {} se não conseguir um
## tabuleiro válido e único após as tentativas determinísticas.
static func board_for_date(key: String) -> Dictionary:
	var seed_base: int = seed_for_key(key)
	for salt in range(24):
		var board: Dictionary = PuzzleGenerator.generate(BOARD_SIZE, seed_base + salt * 104729, 1600)
		if board.is_empty():
			continue
		var regions: Array = board["regions"]
		var solution: Array = board["solution"]
		if PuzzleSolver.is_valid_solution(BOARD_SIZE, regions, solution) \
				and PuzzleSolver.count_solutions(BOARD_SIZE, regions, 2) == 1:
			var out: Dictionary = board.duplicate(true)
			out["date"] = key
			out["daily_seed"] = seed_base + salt * 104729
			return out
	return {}

static func is_unlocked(profile: Dictionary) -> bool:
	return maxi(1, int(profile.get("current_level", 1))) >= UNLOCK_LEVEL

static func completed_dates(profile: Dictionary) -> Array:
	var daily: Variant = profile.get("daily", {})
	if typeof(daily) != TYPE_DICTIONARY:
		return []
	var dates: Variant = (daily as Dictionary).get("completed_dates", [])
	return dates if dates is Array else []

static func is_completed(profile: Dictionary, key: String) -> bool:
	return completed_dates(profile).has(key)

## Registra a conclusão do dia sem duplicar. Devolve true se foi a primeira vez.
static func record_completion(profile: Dictionary, key: String) -> bool:
	if not valid_key(key):
		return false
	var daily: Dictionary = profile.get("daily", {}) if typeof(profile.get("daily", {})) == TYPE_DICTIONARY else {}
	var dates: Array = []
	for item in daily.get("completed_dates", []):
		var k: String = str(item)
		if valid_key(k) and not dates.has(k):
			dates.append(k)
	var first_time: bool = not dates.has(key)
	if first_time:
		dates.append(key)
	dates.sort()
	daily["completed_dates"] = dates
	daily["last_completed"] = key
	daily["completed_count"] = dates.size()
	daily["streak"] = current_streak(dates, key)
	profile["daily"] = daily
	return first_time

static func completed_count(profile: Dictionary) -> int:
	return completed_dates(profile).size()

## Sequência de dias consecutivos concluídos até `today_key` (sem punição:
## se hoje ainda não foi jogado, conta a sequência até ontem).
static func current_streak(dates: Array, today_key: String) -> int:
	if not valid_key(today_key):
		return 0
	var set_dates: Dictionary = {}
	for item in dates:
		var k: String = str(item)
		if valid_key(k):
			set_dates[k] = true
	var cursor: String = today_key
	if not set_dates.has(cursor):
		cursor = prev_key(today_key)
		if not set_dates.has(cursor):
			return 0
	var streak: int = 0
	while set_dates.has(cursor):
		streak += 1
		cursor = prev_key(cursor)
		if streak > 4000:
			break
	return streak

## Dia anterior no formato AAAA-MM-DD (aritmética de calendário via Unix).
static func prev_key(key: String) -> String:
	if not valid_key(key):
		return ""
	var parts: PackedStringArray = key.split("-")
	var dt := { "year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]), "hour": 12 }
	var unix: int = int(Time.get_unix_time_from_datetime_dict(dt)) - 86400
	var back: Dictionary = Time.get_datetime_dict_from_unix_time(unix)
	return key_from_datetime(back)

static func streak_for_profile(profile: Dictionary) -> int:
	var daily: Variant = profile.get("daily", {})
	if typeof(daily) != TYPE_DICTIONARY:
		return 0
	var raw_streak: int = int((daily as Dictionary).get("streak", 0))
	var computed: int = current_streak(completed_dates(profile), today_key())
	return maxi(raw_streak, computed)
