class_name Main
extends Node
## The playable race: living-room track, two cars, split screen. Car ids come from `selected_ids`.

static var selected_ids: Array[String] = ["car9", "car4"]
static var player_count := 1              # human players: 1 (full screen) or 2 (split screen)

const GRID_SIZE := 6                      # humans plus computer cars

signal menu_requested
signal rematch_requested

var race_countdown := 3.0
var auto_menu := true            # switch back to car selection when the menu is requested
var _race_over := false
var cars: Array[RcCar] = []     # humans first, then computer cars
var humans: Array[RcCar] = []
var race: RaceController
var split_screen: SplitScreen
var room: LivingRoomTrack
var huds: Array[Hud] = []
var results_table: ResultsTable


func _ready() -> void:
	InputSetup.install(player_count)
	get_viewport().disable_3d = true            # the window itself shows only the two sub-viewports
	room = PlayroomTrack.new()
	add_child(room)
	var touch := TouchControls.new()
	touch.layout = "race"
	add_child(touch)
	split_screen = SplitScreen.new()
	add_child(split_screen)
	for i in GRID_SIZE:
		var car := RcCar.new()
		room.add_child(car)
		car.setup(selected_ids[i] if i < player_count else CarCatalog.IDS[(i * 3) % CarCatalog.IDS.size()])
		cars.append(car)
		if i < player_count:
			humans.append(car)
			split_screen.add_player(i, car)
	race = RaceController.new()
	for i in range(player_count, GRID_SIZE):
		race.ai_players.append(i)
		if i % 2 == 1:
			race.ai_shortcut_players.append(i)
	race.track = room.track
	race.countdown_seconds = race_countdown
	add_child(race)
	for i in player_count:
		var hud := Hud.new()
		split_screen.viewport_of(i).add_child(hud)
		hud.bind(race, i)
		hud.bind_weapon(cars[i])
		huds.append(hud)
	race.race_over.connect(_on_race_over)
	race.start(cars)


func _physics_process(_delta: float) -> void:
	for i in humans.size():
		var a := InputSetup.axes(i)
		humans[i].set_input(a["throttle"], a["steer"], a["handbrake"])
		if Input.is_action_just_pressed("p%d_weapon" % (i + 1)):
			humans[i].use_weapon()
		if Input.is_action_just_pressed("p%d_reset" % (i + 1)):
			humans[i].reset_to(TrackBuilder.nearest_road_transform(race.track, humans[i].global_position))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		request_menu()
	elif _race_over and (event.is_action_pressed("p1_handbrake") or event.is_action_pressed("p2_reset")):
		request_rematch()


func _on_race_over() -> void:
	_race_over = true
	var names: Array[String] = []
	for i in cars.size():
		names.append("%s (%s)" % ["P%d" % (i + 1) if i < player_count else "CPU %d" % (i + 1), cars[i].car_id])
	var layer := CanvasLayer.new()
	add_child(layer)
	results_table = ResultsTable.new()
	layer.add_child(results_table)
	results_table.show_results(race.results(), names)


func request_rematch() -> void:
	rematch_requested.emit()
	if auto_menu and is_inside_tree():
		get_tree().reload_current_scene()


func request_menu() -> void:
	menu_requested.emit()
	if auto_menu and is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/car_select.tscn")
