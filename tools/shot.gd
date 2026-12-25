extends SceneTree
## Geliştirme testi: ekranları gezip görüntü kaydeder.
var game: Node
var frame := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/gs/")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("/tmp/gs/" + name + ".png")

func _process(_d: float) -> bool:
	frame += 1
	match frame:
		10: _shot("01"); game.set_mode("menu")
		60: _shot("02"); game.ui._open_shop("outfit")
		70: game.ui._browse(2)
		90: _shot("03"); game.ui._open_shop("character")
		100: game.ui._browse(3)
		120: _shot("04"); game.start_run()
		180: _shot("05_chase"); game.safe = 999.0
		500: _shot("06"); game.pause()
		510: _shot("07"); return true
	return false
