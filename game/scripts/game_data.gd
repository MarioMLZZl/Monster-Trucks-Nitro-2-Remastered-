class_name GameData
## Leagues, tracks, entry fees and prizes, as in the original game.

const LEAGUES := [
	["Amateur Open", "league_amateur"], ["Monster Truck Club of America", "league_club_america"],
	["Monster Truck Pro League", "league_pro"], ["World Tour", "league_worldttour"],
	["Adventure League", "league_adventure"], ["Award Races", "league_award"],
]
const SPRINTS := ["Sunday Sprint", "Top Sprint", "Champion Sprint"]
const SPRINT_IMAGES := ["sprint_sunday", "sprint_top", "sprint_champ"]

## name, scene, entry fee, prizes for the three sprints. Four tracks per league;
## the truck is the track number modulo four.
const TRACKS := [
	["Thousand Lakes Path", "ThousandLakes", 0, [25, 50, 75]],
	["Central Monster Park", "MonsterPark", 0, [25, 50, 75]],
	["Rocket Mountains", "RocketTestingZone", 0, [25, 50, 75]],
	["Monster Deliveryman", "MonsterDelivery", 0, [25, 50, 75]],
	["Wasteland Raceway", "AmWastelandRaceway", 250, [400, 450, 500]],
	["Landfill Raceday", "AmLandfillRace", 250, [400, 450, 500]],
	["Rockethammer Festival", "AmRockethammer", 250, [400, 450, 500]],
	["Truckers Dreamrace", "AmTruckersDream", 250, [400, 450, 500]],
	["Serious Tirework Race", "ProSeriousTirework", 1500, [2000, 2500, 3000]],
	["Clearcutting Forest Course", "ProClearCutting", 1500, [2000, 2500, 3000]],
	["Mad Engineers Skyway", "ProMadEngineer", 1500, [2000, 2500, 3000]],
	["Express Delivery Contest", "ProExpressDelivery", 1500, [2000, 2500, 3000]],
	["Nordic Air Show", "TourNordicAir", 10000, [12500, 15000, 17500]],
	["Military Showoff", "TourMilitaryShowoff", 10000, [12500, 15000, 17500]],
	["Speed World Record", "TourSpeedRecord", 15000, [18500, 22000, 24000]],
	["Ultimate Stadium Mayhem", "TourStadiumMayhem", 15000, [18500, 22000, 24000]],
	["Head Over Hills", "HeadOverHills", 20000, [25000, 27000, 30000]],
	["Forgotten Road", "ForgottenRoad", 20000, [25000, 27000, 30000]],
	["Crash Site", "CrashSite", 20000, [25000, 27000, 30000]],
	["Sight Seeing", "SightSeeing", 20000, [25000, 27000, 30000]],
	["Grand Canyon", "AwardGrandCanyon", 0, [1000, 1500, 2000]],
	["Unstoppable", "AwardUnstoppable", 0, [1000, 1500, 2000]],
	["Moonrocket", "AwardMoonrocket", 0, [1000, 1500, 2000]],
	["Highway Blast", "AwardTotalExplode", 0, [1000, 1500, 2000]],
	["Formula Bonus Test", "FormulaTest", 0, [0, 0, 0]],
]

## Index of the bonus track that uses the FORMULA truck.
const FORMULA_TRACK := 24


## The last four tracks open with these awards.
const AWARDS := [
	["Stars'n Stripes", "Have $100,000"],
	["Animal Attack", "Win every ATV Champion Sprint"],
	["Rocket Wings", "Win every Rocket Champion Sprint"],
	["In Flames", "Win every MAC Champion Sprint"],
]
const FIRST_AWARD_TRACK := 20


## Why a track cannot be raced yet, or "" when it can.
static func lock_reason(i: int) -> String:
	if Save.open_all:
		return ""
	if i == FORMULA_TRACK:
		return "" if Save.formula_unlocked else "Buy the FORMULA truck with the BONUS button"
	if i >= FIRST_AWARD_TRACK:
		var a := i - FIRST_AWARD_TRACK
		return "" if a in Save.awards else AWARDS[a][1]
	return "" if Save.money >= TRACKS[i][2] else "You need $%s to enter" % Ui.cash(TRACKS[i][2])


static func fee(i: int) -> int:
	return 0 if Save.open_all else TRACKS[i][2]


## Gives the awards that have just been earned. Returns their names.
static func check_awards() -> PackedStringArray:
	var got := PackedStringArray()
	for a in AWARDS.size():
		if a in Save.awards:
			continue
		var ok := Save.money >= 100000
		if a > 0:
			ok = true
			for t in range(a, FIRST_AWARD_TRACK, 4):
				if Save.trophy(TRACKS[t][1]) < 3:
					ok = false
		if ok:
			Save.awards.append(a)
			got.append(AWARDS[a][0])
	return got


## Tracks already converted to Godot. The menu shows only these.
static func available() -> Array[int]:
	var r: Array[int] = []
	for i in TRACKS.size():
		if ResourceLoader.exists(scene_path(i)):
			r.append(i)
	return r


static func scene_path(i: int) -> String:
	return "res://tracks/%s.tscn" % TRACKS[i][1]


static func truck(i: int) -> Dictionary:
	if i == FORMULA_TRACK:
		return TruckSpecs.FORMULA
	return TruckSpecs.ALL[i % 4]
