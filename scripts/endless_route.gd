extends RefCounted

const START := Vector3(0, 12, 8)
const GATES_PER_CHUNK := 7
const ORIGIN_LIMIT := -2048.0

var seed_value: int
var total_distance := 0.0
var streak_origin := 0.0
var longest_streak := 0.0
var rescues := 0


func _init(initial_seed: int) -> void:
	seed_value = initial_seed


func make_chunk(index: int, origin: Vector3) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(seed_value, index))
	var points: Array = [origin]
	var hazards: Array[int] = []
	var sparks: Array[int] = [3]
	var pressure := minf(index / 18.0, 1.0)
	var width := lerpf(7.8, 5.9, pressure)
	var center := origin
	var turn := -1.0 if rng.randi() % 2 == 0 else 1.0
	for gate in range(1, GATES_PER_CHUNK + 1):
		var first := index == 0 and gate == 1
		var spacing := rng.randf_range(43.0, 50.0) - pressure * 4.0
		var x := center.x + turn * rng.randf_range(3.0, 16.0 + pressure * 7.0)
		var y := center.y + rng.randf_range(-8.5, 8.5) * (1.0 + pressure * 0.4)
		if first:
			x = origin.x
			y = origin.y
		elif gate == GATES_PER_CHUNK:
			y = lerpf(center.y, 19.0, 0.35)
		center = Vector3(clampf(x, -49.0, 49.0), clampf(y, 10.5, 38.0), center.z - spacing)
		points.append(center)
		if absf(center.x) > 38.0 or (gate % 2 == 0 and rng.randf() < 0.45):
			turn = -turn
		if index >= 1 and gate > 1 and gate < GATES_PER_CHUNK and rng.randf() < 0.20 + pressure * 0.35:
			hazards.append(gate)
	if index % 3 == 1:
		sparks.append(5)
	return {"points": points, "hazards": hazards, "sparks": sparks, "radius": width}


func advance(meters: float) -> void:
	total_distance += maxf(0.0, meters)
	longest_streak = maxf(longest_streak, streak_distance())


func recover() -> void:
	rescues += 1
	streak_origin = total_distance


func streak_distance() -> float:
	return total_distance - streak_origin
