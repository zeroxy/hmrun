extends Node

var enabled := true
var players: Array[AudioStreamPlayer] = []
var bgm_player: AudioStreamPlayer
var streams := {}

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -16.0
	add_child(bgm_player)
	for name in ["jump", "double_jump", "punch", "break", "collect", "hurt", "button", "clear", "pop"]:
		streams[name] = load("res://assets/audio/%s.wav" % name)
	var bgm: AudioStreamWAV = load("res://assets/audio/bgm.wav")
	if bgm:
		bgm.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bgm.loop_begin = 0
		bgm.loop_end = int(bgm.get_length() * bgm.mix_rate)
		bgm_player.stream = bgm

func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		bgm_player.stop()
	elif not bgm_player.playing:
		bgm_player.play()

func start_bgm() -> void:
	if enabled and not bgm_player.playing:
		bgm_player.play()

func play(name: String) -> void:
	if not enabled or not streams.has(name):
		return
	for p in players:
		if not p.playing:
			p.stream = streams[name]
			p.play()
			return
