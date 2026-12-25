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
	if game.mode == "play" and frame < 900:
		game.safe = maxf(game.safe, 0.0) if frame > 700 else 999.0
	match frame:
		10: _shot("01"); game.set_mode("menu")
		50: _shot("02"); game.ui._open_shop("outfit")
		60: game.ui._browse(2)
		80: _shot("03"); game.set_mode("powers")
		100: _shot("04"); game.start_run()
		160: _shot("05")
		300: _shot("06"); game._collect("wings")
		420: _shot("07"); game.powers.wings = 0.0; game._collect("board"); game._collect("magnet")
		520: _shot("08"); game.act("up")
		535: _shot("09")
		640: _shot("10"); game._clear_items(); game._spawn_train(1); game._spawn_train(0); game.next_row = 999.0; game.powers.board = 0.0
		710: _shot("10b")
		760: _shot("11"); game.y = 1.6; game.ground = 1.6
		775: _shot("11b")
		790: _shot("12a")
		830: _shot("12"); game.act("down")
		850: _shot("13"); game.safe = 0.0; game.chase = 0.0; game._crash()
		890: _shot("14"); game.safe = 0.0; game._crash()
		930: _shot("15"); return true
	return false
