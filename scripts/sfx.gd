extends Node
## Tüm sesler kodla üretilir; dışarıdan ses dosyası yok.

const RATE := 22050
var sounds := {}
var players: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var next := 0

func _ready() -> void:
	sounds.coin = _tone([1318.0, 1975.0], 0.05, 0.25)
	sounds.jump = _sweep(300.0, 720.0, 0.18, 0.25)
	sounds.slide = _sweep(500.0, 160.0, 0.2, 0.2)
	sounds.hit = _sweep(180.0, 40.0, 0.4, 0.6, 0.5)
	sounds.power = _tone([523.0, 659.0, 784.0, 1046.0], 0.08, 0.3)
	sounds.click = _tone([880.0], 0.04, 0.2)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	music.stream = _music()
	music.volume_db = -10.0
	add_child(music)
	apply()

func apply() -> void:
	if Data.state.sound and not music.playing:
		music.play()
	elif not Data.state.sound:
		music.stop()

func play(sound: String) -> void:
	if not Data.state.sound:
		return
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = sounds[sound]
	p.play()

func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w

func _tone(notes: Array, length: float, volume: float) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for f in notes:
		var n := int(length * RATE)
		for i in n:
			s.append(sin(TAU * f * i / RATE) * volume * (1.0 - float(i) / n))
	return _wav(s)

func _sweep(from: float, to: float, length: float, volume: float, noise := 0.0) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	var n := int(length * RATE)
	var phase := 0.0
	for i in n:
		var k := float(i) / n
		phase += TAU * lerpf(from, to, k) / RATE
		s.append((sin(phase) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise) * volume * (1.0 - k))
	return _wav(s)

func _music() -> AudioStreamWAV:
	var bass := [110.0, 110.0, 87.3, 98.0]
	var arp := [1.0, 1.5, 2.0, 2.4, 3.0, 2.4, 2.0, 1.5]
	var s := PackedFloat32Array()
	var step := int(0.14 * RATE)
	for bar in bass.size():
		for note in 16:
			var f: float = bass[bar]
			var lead: float = f * 2.0 * arp[note % arp.size()]
			for i in step:
				var t := float(i) / RATE
				var k := float(i) / step
				var v := signf(sin(TAU * f * t)) * 0.07 * (1.0 - k * 0.5)
				v += sin(TAU * lead * t) * 0.09 * (1.0 - k)
				if note % 4 == 0:
					v += sin(TAU * (120.0 - 500.0 * t) * t) * 0.3 * maxf(0.0, 1.0 - k * 1.3)
				s.append(v)
	return _wav(s, true)
