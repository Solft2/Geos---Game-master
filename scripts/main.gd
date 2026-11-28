
extends Node2D

const MAX_LIVES: int = 5

var collected_items: Dictionary = {}
var required_items: Dictionary = {
	"Ferro": 1,
	"Níquel": 1
}
var pending_pickup: Area2D = null


func _ready() -> void:
	$Player.material_collected.connect(_on_material_collected)
	$Player.lives_changed.connect(_on_player_lives_changed)
	$CountdownTimer.timeout.connect(_on_countdown_timeout)

	$Exit.body_entered.connect(_on_exit_body_entered)
	$HUD/PickupDialog/ConfirmButton.pressed.connect(_on_pickup_confirmed)
	$HUD/PickupDialog/CancelButton.pressed.connect(_on_pickup_canceled)
	$Introduction/CenterContainer/Dialog/Content/StartButton.pressed.connect(
		_on_introduction_dismissed
	)
	$RepairPrompt/Overlay/CenterContainer/Dialog/Content/Actions/YesButton.pressed.connect(
		_on_repair_confirmed
	)
	$RepairPrompt/Overlay/CenterContainer/Dialog/Content/Actions/NoButton.pressed.connect(
		_on_repair_canceled
	)
	$GameOver/Overlay/CenterContainer/Dialog/Content/Actions/RestartButton.pressed.connect(
		_on_game_over_restart_pressed
	)
	$GameOver/Overlay/CenterContainer/Dialog/Content/Actions/MenuButton.pressed.connect(
		_on_game_over_menu_pressed
	)

	_on_player_lives_changed($Player.lives)
	$CountdownTimer.start()
	_update_countdown_display()
	update_objective_display()
	get_tree().paused = true


func _on_introduction_dismissed() -> void:
	$Introduction.hide()
	get_tree().paused = false


func _process(_delta: float) -> void:
	_update_countdown_display()


func _update_countdown_display() -> void:
	var seconds_left := ceili($CountdownTimer.time_left)
	var minutes := int(seconds_left / 60)
	var seconds := seconds_left % 60
	$HUD/CountdownLabel.text = "%d:%02d" % [minutes, seconds]


func _on_countdown_timeout() -> void:
	$Player.take_damage(true)

	if $Player.lives > 0:
		$CountdownTimer.start()
	else:
		$HUD/CountdownLabel.text = "0:00"

	_update_countdown_display()


func _on_player_lives_changed(lives: int) -> void:
	var hearts := ""

	for index in range(MAX_LIVES):
		hearts += "♥ " if index < lives else "♡ "

	$HUD/HeartsLabel.text = hearts.strip_edges()
	if lives <= 0:
		$CountdownTimer.stop()
		$HUD/CountdownLabel.text = "0:00"
		$GameOver/Overlay.show()
		get_tree().paused = true


func _on_material_collected(item_name: String) -> void:
	collected_items[item_name] = (
		collected_items.get(item_name, 0) + 1
	)

	update_objective_display()


func show_pickup_dialog(item: Area2D) -> void:
	pending_pickup = item
	var dialog_style := StyleBoxFlat.new()
	dialog_style.bg_color = item.info_box_color
	dialog_style.border_color = Color(0.08, 0.08, 0.08, 1)
	dialog_style.set_border_width_all(3)
	$HUD/PickupDialog.add_theme_stylebox_override("panel", dialog_style)
	$HUD/PickupDialog.visible = true
	$HUD/PickupDialog/TitleLabel.hide()
	$HUD/PickupDialog/DetailsLabel.text = item.scientific_info
	$HUD/PickupDialog/DetailsLabel.show()
	$HUD/PickupDialog/IdBadge.hide()
	$HUD/PickupDialog/MaterialIdLabel.hide()
	get_tree().paused = true


func hide_pickup_dialog() -> void:
	pending_pickup = null
	$HUD/PickupDialog.visible = false
	get_tree().paused = false


func _on_pickup_confirmed() -> void:
	if pending_pickup != null:
		pending_pickup.confirm_pickup($Player)
		hide_pickup_dialog()


func _on_pickup_canceled() -> void:
	hide_pickup_dialog()


func update_objective_display() -> void:
	if _has_required_items():
		$HUD/ScanPanel/ScanLabel.text = (
			"Materiais coletados com sucesso!! "
			+ "Volte para a nave depressa."
		)
	else:
		$HUD/ScanPanel/ScanLabel.text = (
			"Objetivo: Coletar "
			+ str(collected_items.get("Ferro", 0)) + "/1 Ferro\n"
			+ "Coletar " + str(collected_items.get("Níquel", 0))
			+ "/1 Níquel"
		)


func _has_required_items() -> bool:
	for item_name in required_items:
		if collected_items.get(item_name, 0) < required_items[item_name]:
			return false

	return true


func _on_exit_body_entered(body: Node2D) -> void:
	if body != $Player:
		return

	if _has_required_items():
		$RepairPrompt/Overlay.show()
		get_tree().paused = true


func _on_repair_confirmed() -> void:
	$RepairPrompt/Overlay.hide()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/Menu.tscn")


func _on_repair_canceled() -> void:
	$RepairPrompt/Overlay.hide()
	get_tree().paused = false


func _on_game_over_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/Main.tscn")


func _on_game_over_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/Menu.tscn")
