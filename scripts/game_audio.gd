extends Node

const SCORE := preload("res://assets/audio/mavi-saat.ogg")
const MOTOR := preload("res://assets/audio/hover.wav")
const TILE_STEP := preload("res://assets/audio/step-tile.wav")
const PATH_STEP := preload("res://assets/audio/step-path.wav")
const MUSIC_LEVEL := 2.5
const CUES := {
	"menu": preload("res://assets/audio/menu.wav"),
	"start": preload("res://assets/audio/start.wav"),
	"gate": preload("res://assets/audio/gate.wav"),
	"miss": preload("res://assets/audio/miss.wav"),
	"boost": preload("res://assets/audio/boost.wav"),
	"brake": preload("res://assets/audio/brake.wav"),
	"finish": preload("res://assets/audio/finish.wav"),
	"shot": preload("res://assets/audio/ops-shot.wav"),
	"slash": preload("res://assets/audio/ops-slash.wav"),
	"guard": preload("res://assets/audio/ops-guard.wav"),
	"pulse": preload("res://assets/audio/ops-pulse.wav"),
}

var _music_bus := -1
var _sound_bus := -1
var _muted := false
var _duck_time := 0.0
var _score: AudioStreamPlayer
var _motor: AudioStreamPlayer
var _steps: Array[AudioStreamPlayer] = []
var _players: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_bus = _ensure_bus(&"Mavi Saat Music")
	_sound_bus = _ensure_bus(&"Mavi Saat Effects")
	var score := SCORE.duplicate() as AudioStreamOggVorbis
	score.loop = true
	_score = _make_player(score, &"Mavi Saat Music", MUSIC_LEVEL)
	_motor = _make_player(_loop(MOTOR), &"Mavi Saat Effects", -69.0)
	_steps.append(_make_player(PATH_STEP, &"Mavi Saat Effects", -19.0))
	_steps.append(_make_player(TILE_STEP, &"Mavi Saat Effects", -19.0))
	for cue: String in CUES:
		var cue_level := -7.0 if cue in ["shot", "slash", "guard", "pulse"] else (-4.5 if cue == "menu" or cue == "brake" else -1.0)
		_players[cue] = _make_player(CUES[cue], &"Mavi Saat Effects", cue_level)
	_score.play()
	_motor.play()
	set_muted(_muted)


func _process(delta: float) -> void:
	_duck_time = maxf(_duck_time - delta, 0.0)
	var target := MUSIC_LEVEL - 6.5 if _duck_time > 0.0 else MUSIC_LEVEL
	_score.volume_db = lerpf(_score.volume_db, target, 1.0 - exp(-delta * (10.0 if _duck_time > 0.0 else 2.0)))


func set_muted(value: bool) -> void:
	_muted = value
	if _music_bus >= 0:
		AudioServer.set_bus_mute(_music_bus, value)
	if _sound_bus >= 0:
		AudioServer.set_bus_mute(_sound_bus, value)


func play_cue(cue: String) -> void:
	var player: AudioStreamPlayer = _players.get(cue)
	if player == null or _muted:
		return
	player.pitch_scale = randf_range(0.985, 1.021) if cue == "gate" else 1.0
	player.play()
	if cue == "finish":
		_duck_time = 1.5


func play_footstep(inside: bool, strength: float) -> void:
	if _muted or _steps.is_empty():
		return
	var step := _steps[int(inside)]
	step.pitch_scale = randf_range(0.91, 1.08)
	step.volume_db = lerpf(-20.0, -12.0, clampf(strength, 0.0, 1.0))
	step.play()


func update_engine(delta: float, speed_ratio: float, boosting: bool, playing: bool) -> void:
	if _motor == null:
		return
	var speed := clampf(speed_ratio, 0.0, 1.3)
	var level := -69.0
	if playing:
		level = -30.0 + speed * 11.0 + float(boosting) * 3.5
	var blend := 1.0 - exp(-delta * 7.0)
	_motor.volume_db = lerpf(_motor.volume_db, level, blend)
	_motor.pitch_scale = lerpf(_motor.pitch_scale, 0.75 + speed * 0.51 + float(boosting) * 0.20, blend)


func _ensure_bus(bus_name: StringName) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
	return idx


func _make_player(stream: AudioStream, bus_name: StringName, level: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus_name
	player.volume_db = level
	player.max_polyphony = 3
	add_child(player)
	return player


func _loop(source: AudioStreamWAV) -> AudioStreamWAV:
	var stream := source.duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream
