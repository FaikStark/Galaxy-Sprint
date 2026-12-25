extends SceneTree
## Geliştirme testi: uzun koşu; rastgele kaydırır, bellek ve düğüm sayısını yazar.
var game: Node
var frame := 0
var deaths := 0

func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)

func _process(_d: float) -> bool:
	frame += 1
	if frame == 5:
		game.start_run()
	if frame < 6:
		return false
	if game.mode == "over":
		deaths += 1
		game.start_run()
	if frame < 18000:
		game.safe = 999.0
	if frame % 37 == 0:
		game.act(["left", "right", "up", "down"].pick_random())
	if frame % 1800 == 0:
		print("t=%d sn hız=%.1f puan=%d nesne=%d düğüm=%d bellek=%dMB ölüm=%d" % [frame / 60, game.speed, game.score(), game.items.size(),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), OS.get_static_memory_usage() / 1048576, deaths])
	return frame >= 27000
