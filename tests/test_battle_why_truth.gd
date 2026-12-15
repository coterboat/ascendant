extends "res://tests/test_case.gd"
## Newcomer round 4: in the turn-12 storm of Crownkeep the "why did that happen" panel read, at the start of round 4,
## "Round 3: the walls (9 of 9) were worth about 60 damage..." over "Thornmane Clans dealt 0 (0 of 0 hits, about 0
## expected) · Aurel Crown dealt 0 (0 of 0 hits...)" and "attacks: 0 of 55 have landed", while the bars stood at 214/439
## and 438/710. The log's counts were right (round 3: 19 of 33 and 23 of 29); the panel paired round 3's caption with
## round 4's totals, which were still empty. Now the totals under a caption are that caption's round until the next
## round's first attack lands, each totals line names its round, and a "Battle so far" line gives the bars' own hp.
## The battle is the recorded one (tests/fixtures/battles/newcomer4_storm.json, rebuilt from the round's turn-12 save).

const Watch := preload("res://ui/battle/battle_watch.gd")


func _storm() -> Dictionary:
	var fx := Watch.load_fixture("newcomer4_storm")
	assert_false(fx.is_empty(), "the recorded storm loads")
	return fx


func _round_start(player: BattlePlayer, n: int) -> int:
	for b in player.beats():
		if b.kind == "round_start" and int(b.round) == n:
			return int(b.i)
	return -1


func test_the_recorded_storm_is_the_one_the_newcomer_watched() -> void:
	var fx := _storm()
	assert_eq(BattleLog.validate(fx.log), [], "the log is well formed")
	assert_eq(String(fx.log.get("siege", {}).get("kind", "")), "storm", "it is a storm")
	var player := BattlePlayer.new(fx.log, fx.report)
	player.seek_beat(_round_start(player, 4) + 1)
	assert_eq(int(player.strength(0).hp), 438, "the Clans' bar at round 4: 438 (the shot)")
	assert_eq(int(player.strength(1).hp), 214, "the Crown's bar at round 4: 214 (the shot)")


func test_round_four_starts_with_round_three_numbers_under_round_three_caption() -> void:
	var fx := _storm()
	var player := BattlePlayer.new(fx.log, fx.report)
	var why := BattleWhy.new(player)
	var p := _round_start(player, 4) + 1
	player.seek_beat(p)
	var m := why.at(p, player.live_state())
	assert_eq(int(m.round), 4, "the playhead is in round 4")
	assert_true(String(m.caption[0].text).begins_with("Round 3:"), "the caption is round 3's: %s" % m.caption[0].text)
	assert_eq(int(m.totals_round), 3, "so the totals are round 3's")
	assert_true(String(m.totals_text).begins_with("Round 3: Thornmane Clans dealt 80 (19 of 33 hits"), m.totals_text)
	assert_true(String(m.totals_text).contains("Aurel Crown dealt 87 (23 of 29 hits"), m.totals_text)
	assert_false(String(m.totals_text).contains("0 of 0"), "no 0 of 0: %s" % m.totals_text)
	assert_false(String(m.now).contains("0 of 55"), "Now doesn't read as a broken count: %s" % m.now)
	assert_true(String(m.now).begins_with("Round 4 begins: 55 attacks to come"), m.now)
	assert_eq(String(m.so_far), "Battle so far: Thornmane Clans 438 of 710 hp (lost 272) · Aurel Crown 214 of 439 hp (lost 225).")
	# Round 4's own numbers are still there for anyone reading "totals".
	for t in m.totals:
		assert_eq(int(t.attacks), 0, "round 4 has no attack landed yet")


func test_every_number_on_the_panel_agrees_with_the_bars_at_every_beat() -> void:
	var fx := _storm()
	var player := BattlePlayer.new(fx.log, fx.report)
	var why := BattleWhy.new(player)
	var n := player.beats().size()
	for p in range(0, n + 1):
		player.seek_beat(p)
		var state := player.live_state()
		var m := why.at(p, state)
		if int(m.round) >= 1:
			var parts := []
			for si in fx.log.sides.size():
				var st := player.strength(si)
				parts.append("%s %d of %d hp (lost %d)" % [String(fx.log.sides[si].name), int(st.hp), int(st.hp_start), int(st.hp_start) - int(st.hp)])
			assert_eq(String(m.so_far), "Battle so far: %s." % " · ".join(parts), "beat %d: the so-far line is the bars'" % p)
		else:
			assert_eq(String(m.so_far), "", "nothing so far before round 1")
		var text := String(m.totals_text)
		if not text.is_empty():
			assert_true(text.begins_with("Round %d" % int(m.totals_round)), "beat %d: the totals name their round: %s" % [p, text])
			assert_false(text.contains("dealt 0 (0 of 0 hits, about 0 expected) · Aurel Crown dealt 0 (0 of 0"),
				"beat %d: never a round of nothing: %s" % [p, text])
		# Until a round's first attack lands, the totals are the caption's round.
		var landed := 0
		for t in m.totals:
			landed += int(t.attacks)
		if landed == 0 and not m.caption.is_empty():
			assert_true(String(m.caption[0].text).begins_with("Round %d" % int(m.totals_round)),
				"beat %d: the caption (%s) and the totals (round %d) are the same round" % [p, m.caption[0].text, int(m.totals_round)])
		# A finished round's totals are the log's round_end numbers.
		if int(m.totals_round) >= 1 and int(m.totals_round) < int(m.round):
			var re: Dictionary = {}
			for e in fx.log.events:
				if e.t == "round_end" and int(e.n) == int(m.totals_round):
					re = e
			for si in fx.log.sides.size():
				var want := "%s dealt %d (%d of %d" % [String(fx.log.sides[si].name), int(re.dealt[si]), int(re.hits[si]), int(re.attacks[si])]
				assert_true(text.contains(want), "beat %d: %s in %s" % [p, want, text])


func test_the_panel_on_screen_shows_it() -> void:
	var fx := _storm()
	var v := BattleSimpleView.new()
	v.controls.remember = false
	assert_eq(v.show_battle(fx.log, fx.report), "", "the storm plays")
	var p := v.player
	p.seek_beat(_round_start(p, 4) + 1)
	v.why_panel.refresh()
	assert_true(v.why_panel.so_far_label.visible, "the so-far line shows")
	assert_true(v.why_panel.so_far_label.text.contains("438 of 710 hp"), v.why_panel.so_far_label.text)
	assert_true(v.why_panel.totals_label.text.begins_with("Round 3: "), v.why_panel.totals_label.text)
	assert_eq(String(v.why_panel.shown.totals_text), v.why_panel.totals_label.text)
	v.free()
