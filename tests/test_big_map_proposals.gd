extends "res://tests/test_case.gd"
## Two proposals for big maps (docs/cloud-run-1222-pace.md "Big maps"), both off as the game ships: per-province payers pay half
## beyond a faction's first few provinces (RulerRules.flat_tithes), and the Wake costs no gold in the first turns
## (MarkRules.free_wake_until). Off, every number is what it was.

const CROWN := "kingdom"
const WAKE := "candlewake"


func _tithed(n: int) -> GameState:
	var s := GameState.create(5, [CROWN, "beasts"], {"rulers": true, "paths": true}, {}, [])
	s.find_faction(CROWN).mandates = [RulerRules.HEAVY_TITHES]
	var held := 0
	for p in s.provinces:
		if held < n and (p.owner == CROWN or p.owner.is_empty()):
			p.owner = CROWN
			held += 1
	return s


func _tithes(s: GameState) -> int:
	return int(TurnResolver.income_of(s, CROWN).modifiers.get(RulerRules.HEAVY_TITHES, 0))


func test_off_every_province_pays_in_full() -> void:
	assert_eq(RulerRules.flat_tithes, 0, "off as the game ships")
	assert_eq(MarkRules.free_wake_until, 0)
	assert_eq(_tithes(_tithed(8)), 8 * RulerRules.TITHE_GOLD)
	assert_eq(RulerRules.flat_pay(8, 1), 8)


func test_flat_tithes_pay_half_beyond_the_first_five() -> void:
	RulerRules.flat_tithes = 5
	assert_eq(_tithes(_tithed(4)), 4 * RulerRules.TITHE_GOLD, "up to five, in full")
	assert_eq(_tithes(_tithed(8)), 5 * RulerRules.TITHE_GOLD + 3 * RulerRules.TITHE_GOLD / 2, "five in full, three at half")
	assert_eq(RulerRules.flat_pay(8, 1), 5 + 1, "Tithe of Light: 5, then half of 3, rounded down")
	assert_eq(RulerRules.flat_pay(5, 1), 5)
	var s := _tithed(8)
	var notes := []
	for p in s.provinces:
		if p.owner == CROWN:
			for m in RulerRules.province_income_parts(s, p.id).mods:
				if m.key == RulerRules.HEAVY_TITHES:
					notes.append(String(m.note))
	assert_true(notes.all(func(n): return n.contains("first 5 provinces, half beyond")), "every line says the rule")
	RulerRules.flat_tithes = 0


func test_the_wake_costs_nothing_before_its_turn() -> void:
	var s := GameState.create(5, [CROWN, WAKE], {"rulers": true}, {}, [])
	var cost := func() -> int: return int(TurnResolver.income_of(s, WAKE).modifiers.get(MarkRules.INCOME_KEY, 0))
	var before: int = cost.call()
	assert_true(before < 0, "the Wake costs the Candlewake gold from the start (%d)" % before)
	MarkRules.free_wake_until = 6
	assert_eq(cost.call(), 0, "free before turn 6")
	s.current_turn = 6
	assert_true(cost.call() < 0, "and it costs again from turn 6")
	MarkRules.free_wake_until = 0
