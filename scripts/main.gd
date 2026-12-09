extends Node
## Root scene. Owns the current screen and swaps between menu and run.

var _current: Node = null


func _ready() -> void:
	show_main_menu()


func show_main_menu() -> void:
	_clear()
	get_tree().paused = false
	var menu := MainMenu.new()
	menu.name = "MainMenu"
	menu.start_pressed.connect(start_game)
	_current = menu
	add_child(menu)


func start_game() -> void:
	_clear()
	get_tree().paused = false
	var game := Game.new()
	game.name = "Game"
	game.exit_to_menu.connect(func() -> void: call_deferred("show_main_menu"))
	game.restart_requested.connect(func() -> void: call_deferred("start_game"))
	_current = game
	add_child(game)


func _clear() -> void:
	if _current != null and is_instance_valid(_current):
		remove_child(_current)
		_current.queue_free()
	_current = null
