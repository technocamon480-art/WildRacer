extends Node
## Autoloaded "World": analytic terrain height field, race-gate layout and shared helpers.

const MAP_SIZE := 1800.0
const HALF_MAP := MAP_SIZE * 0.5
const HILL_START := 150.0
const HILL_END := 520.0
const PLAY_RADIUS := 780.0

var noise_a := FastNoiseLite.new()
var noise_b := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()

## Race gates (checkpoints) as 2D positions; y is derived from the height field.
var gate_points: Array[Vector2] = [
	Vector2(150, -40),
	Vector2(215, 90),
	Vector2(190, 235),
	Vector2(60, 320),
	Vector2(-110, 330),
	Vector2(-250, 250),
	Vector2(-330, 110),
	Vector2(-330, -80),
	Vector2(-240, -230),
	Vector2(-90, -310),
	Vector2(90, -300),
	Vector2(210, -190),
	Vector2(245, -90),
]

func _ready() -> void:
	rng.seed = 20261229
	noise_a.seed = 90210
	noise_a.frequency = 0.0035
	noise_a.fractal_octaves = 4
	noise_a.fractal_lacunarity = 2.1
	noise_a.fractal_gain = 0.5
	noise_b.seed = 4242
	noise_b.frequency = 0.02
	noise_b.fractal_octaves = 2

## Terrain height (metres) at a world XZ position.
func height(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var mask := smoothstep(HILL_START, HILL_END, d)
	var h := noise_a.get_noise_2d(x, z) * 30.0 * mask
	h += noise_b.get_noise_2d(x + 500.0, z - 500.0) * 4.0 * smoothstep(70.0, 220.0, d)
	# Distant mountains for a horizon silhouette.
	var m := noise_a.get_noise_2d(x * 0.5 + 2000.0, z * 0.5 - 1500.0)
	h += maxf(0.0, m) * 95.0 * smoothstep(520.0, 950.0, d)
	# Signature hill with a view, east of the festival site.
	h += 55.0 * exp(-((x - 380.0) * (x - 380.0) + (z + 260.0) * (z + 260.0)) / (2.0 * 190.0 * 190.0))
	return h

## Approximate upward normal of the terrain at XZ.
func ground_normal(x: float, z: float) -> Vector3:
	var e := 2.5
	var hl := height(x - e, z)
	var hr := height(x + e, z)
	var hd := height(x, z - e)
	var hu := height(x, z + e)
	return Vector3(hl - hr, 2.0 * e, hd - hu).normalized()

## 0 = flat, 1 = vertical.
func slope(x: float, z: float) -> float:
	return 1.0 - ground_normal(x, z).y

func gate_count() -> int:
	return gate_points.size()

func gate_position(i: int) -> Vector3:
	var p := gate_points[i % gate_points.size()]
	var lift := 4.5
	return Vector3(p.x, height(p.x, p.y) + lift, p.y)

## Direction from gate i towards gate i + 1 (flattened).
func gate_direction(i: int) -> Vector3:
	var d := gate_position(i + 1) - gate_position(i)
	d.y = 0.0
	if d.length_squared() < 0.01:
		return Vector3.FORWARD
	return d.normalized()

func spawn_position() -> Vector3:
	return Vector3(0.0, height(0.0, -46.0) + 1.2, -46.0)

func spawn_heading() -> float:
	var d := gate_position(0) - spawn_position()
	return atan2(-d.x, -d.z)

## Random point on the terrain within an annulus, rejecting steep slopes.
func random_ground_point(min_r: float, max_r: float, max_slope: float) -> Vector3:
	for i in 80:
		var ang := rng.randf_range(0.0, TAU)
		var r := sqrt(rng.randf()) * (max_r - min_r) + min_r
		var x := cos(ang) * r
		var z := sin(ang) * r
		if slope(x, z) <= max_slope:
			return Vector3(x, height(x, z), z)
	return Vector3(rng.randf_range(-max_r, max_r), 0.0, rng.randf_range(-max_r, max_r))
