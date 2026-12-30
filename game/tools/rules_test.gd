extends RefCounted
## Checks entry fees, locks, prizes and awards.
##   godot --headless --fixed-fps 40 --path . -- --test - res://tools/rules_test.gd

var fails := 0


func check(what: String, ok: bool, extra = "") -> void:
	if not ok: fails += 1
	print("%s  %s  %s" % ["ok  " if ok else "FAIL", what, extra])


func finish(main: Node, win: bool) -> void:
	main.state = main.State.FINISHING
	main.race.over = true
	main.race.time = 30.0
	main.race.rival.finished = true
	main.race.rival.finish_time = 40.0 if win else 20.0
	main._show_results()


func run(t: TestRun, _folder: String) -> void:
	var main := t.main
	var ui := t.ui
	t.set_physics_process(false)
	main._test = null # the real rules, with the player's sprint
	Save.money = 0; Save.trophies = {}; Save.awards = []; Save.best = {}; Save.open_all = false
	check("25 tracks are available", GameData.available().size() == 25)
	for i in 24:
		var lock := GameData.lock_reason(i)
		if (i < 4) != (lock == ""):
			check("only the first four tracks are open at the start", false, GameData.TRACKS[i][0])
	Save.money = 249
	check("$249 is not enough for a $250 track", GameData.lock_reason(4) != "")
	Save.money = 300
	check("$300 is enough", GameData.lock_reason(4) == "")
	main.enter_race(4)
	check("the entry fee is paid", Save.money == 50, Save.money)
	main.restart()
	check("restarting during the race is free", Save.money == 50)
	finish(main, false)
	check("losing gives nothing", Save.money == 50 and Save.trophy("AmWastelandRaceway") == 0)
	main.restart()
	check("retry after losing is free, even without the fee", main.state == main.State.COUNTDOWN and Save.money == 50)
	finish(main, true)
	check("winning the Sunday Sprint pays $400", Save.money == 450 and Save.trophy("AmWastelandRaceway") == 1, Save.money)
	main.restart()
	check("racing again after a win costs the fee", Save.money == 200 and main.sprint == 2, "money %d sprint %d" % [Save.money, main.sprint])
	finish(main, true)
	check("Top Sprint pays $450", Save.money == 650 and Save.trophy("AmWastelandRaceway") == 2, Save.money)
	Save.money = 100
	main.restart()
	check("no money, no race", main.state == main.State.RESULTS and Save.money == 100)
	main.to_menu()
	check("back on the same track in the menu", ui.current() == "select" and ui._tracks[ui._track] == 4)
	main.start_race(4)
	check("third time is the Champion Sprint", main.sprint == 3)
	finish(main, true)
	main.to_menu()
	check("a fully won track suggests the next one", ui._tracks[ui._track] == 5)
	for k in range(1, 20, 4): Save.trophies[GameData.TRACKS[k][1]] = 3
	Save.trophies[GameData.TRACKS[17][1]] = 2
	check("four of five ATV championships are not enough", GameData.check_awards().is_empty())
	main.start_race(17)
	finish(main, true)
	check("the fifth one gives Animal Attack", 1 in Save.awards and "Animal Attack" in ui._results.award.text, ui._results.award.text)
	check("Unstoppable is open, Moonrocket is not", GameData.lock_reason(21) == "" and GameData.lock_reason(22) != "")
	Save.money = 99990
	main.start_race(0)
	finish(main, true)
	check("$100,000 opens Grand Canyon", 0 in Save.awards and GameData.lock_reason(20) == "", Save.money)
	Save.money = 0
	Save.open_all = true
	var closed := 0
	for i in 24:
		if GameData.lock_reason(i) != "": closed += 1
	main.enter_race(15)
	check("'open all tracks' opens everything for free", closed == 0 and Save.money == 0 and main.race.truck.spec.name == "MAC")
	main.to_menu()
	ui.open_awards()
	check("awards screen", ui.current() == "awards" and ui._awards[0][1].text == "WON")
	for i in 24:
		ui.open_select(i)
		if ui._select.card.texture == null or ui._select.league.texture == null:
			check("picture for every track", false, GameData.TRACKS[i][0])
	Save.open_all = false
	Save.money = 1
	Save.formula_unlocked = false
	check("FORMULA track starts locked", GameData.lock_reason(GameData.FORMULA_TRACK) != "")
	ui._on_bonus_pressed()
	check("BONUS buys FORMULA for $1", Save.formula_unlocked and Save.money == 0)
	check("FORMULA track opens after purchase", GameData.lock_reason(GameData.FORMULA_TRACK) == "")
	main.start_race(GameData.FORMULA_TRACK)
	check("FORMULA track uses FORMULA truck", main.race.truck.spec.name == "Formula")
	main.to_menu()
	print("RESULT: %d failures" % fails)
