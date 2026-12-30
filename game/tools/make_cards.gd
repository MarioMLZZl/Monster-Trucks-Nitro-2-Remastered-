extends RefCounted
## Makes the menu picture of every track from the game itself.
##   godot --path . --fixed-fps 40 --resolution 1200x300 -- --test assets/ui res://tools/make_cards.gd [numbers]

const Pictures := preload("res://tools/pictures.gd")
const SPOTS := { # where the truck is, and its angle
	"ThousandLakes": [Vector3(-1539.33, 332.80, 165.27), 28.6],
	"MonsterPark": [Vector3(-1755.79, 296.38, 165.27), -18.0],
	"RocketTestingZone": [Vector3(-1445.83, 406.05, 165.27), -343.7],
	"MonsterDelivery": [Vector3(-1624.87, 348.02, 165.27), 48.0],
	"AmWastelandRaceway": [Vector3(-1529.95, 295.63, 165.27), 8.4],
	"AmLandfillRace": [Vector3(-1820.34, 295.44, 165.27), 7.1],
	"AmRockethammer": [Vector3(-1580.68, 311.45, 165.27), -22.5],
	"AmTruckersDream": [Vector3(-1764.11, 296.10, 165.27), 17.3],
	"ProSeriousTirework": [Vector3(-1646.22, 397.22, 165.27), -353.9],
	"ProClearCutting": [Vector3(-1677.22, 275.26, 165.27), 62.8],
	"ProMadEngineer": [Vector3(-1529.19, 408.01, 165.27), 268.8],
	"ProExpressDelivery": [Vector3(-1410.12, 296.17, 165.27), -334.4],
	"TourNordicAir": [Vector3(-1763.72, 319.89, 165.27), -84.0],
	"TourMilitaryShowoff": [Vector3(-1755.48, 305.20, 165.27), 51.8],
	"TourSpeedRecord": [Vector3(-1422.50, 295.15, 165.27), 3.0],
	"TourStadiumMayhem": [Vector3(-1718.13, 308.70, 165.27), 250.0],
	"HeadOverHills": [Vector3(-1639.59, 325.99, 165.27), -257.0],
	"ForgottenRoad": [Vector3(-1489.19, 314.68, 162.75), 36.0],
	"CrashSite": [Vector3(-1512.74, 308.99, 162.75), -344.7],
	"SightSeeing": [Vector3(-1599.09, 304.73, 165.27), 319.9],
	"AwardGrandCanyon": [Vector3(-1275.14, 462.15, 165.27), 21.1],
	"AwardUnstoppable": [Vector3(-1462.37, 248.08, 165.27), 34.5],
	"AwardMoonrocket": [Vector3(-1250.90, 850.47, 165.27), 76.7],
	"AwardTotalExplode": [Vector3(-1648.49, 335.76, 166.52), -329.8],
}


func run(t: TestRun, folder: String) -> void:
	var tree := t.get_tree()
	t.main._close_backdrop()
	t.ui.visible = false
	var only: Array[int] = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int(): only.append(int(a))
	for i in GameData.TRACKS.size():
		if not only.is_empty() and not i in only: continue
		var race := Race.new()
		tree.root.add_child(race)
		race.setup(i, 1)
		var s: Array = SPOTS[GameData.TRACKS[i][1]]
		Pictures.place(race.truck, s[0], s[1])
		race.rival.visible = false
		race.process_mode = Node.PROCESS_MODE_DISABLED
		race.camera.look_at_from_position(s[0] + Vector3(2, 1.6, 15), s[0] + Vector3(3.5, 0.4, 0))
		for f in 4: await tree.process_frame
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_jpg("%s/card_%s.jpg" % [folder, GameData.TRACKS[i][1]], 0.92)
		race.free()
		await tree.process_frame
