extends MeshInstance3D
class_name SkiTrail

## Two thin ski tracks pressed into the snow behind the player. Rebuilds an
## ImmediateMesh ribbon from recent grounded positions. Each track is drawn as
## a soft shaded groove with a faint rim highlight that fades with age.

const MAX_POINTS := 150
const SAMPLE_DISTANCE := 0.5
const TRAIL_SHADER := preload("res://shaders/ski_trail.gdshader")

var _segments: Array = []  # each entry: Array of [left ski pair, right ski pair]
var _im: ImmediateMesh
var _mat: ShaderMaterial

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_im = ImmediateMesh.new()
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = TRAIL_SHADER
	_mat.render_priority = 1
	_segments.append([])

func add_sample(ski_a0: Vector3, ski_a1: Vector3, ski_b0: Vector3, ski_b1: Vector3) -> void:
	var seg: Array = _segments[_segments.size() - 1]
	seg.append([ski_a0, ski_a1, ski_b0, ski_b1])
	if seg.size() > MAX_POINTS:
		seg.pop_front()
	_rebuild()

func break_segment() -> void:
	if _segments[_segments.size() - 1].size() > 0:
		_segments.append([])
		if _segments.size() > 14:
			_segments.pop_front()

func _rebuild() -> void:
	_im.clear_surfaces()
	for seg in _segments:
		var count: int = seg.size()
		if count < 2:
			continue
		for side in range(2):
			_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
			for i in range(count):
				var sample: Array = seg[i]
				var age := float(i + 1) / float(count)
				# Gentle fade-in at the oldest end, fully opaque at the skier.
				var alpha := smoothstep(0.0, 0.30, age)
				var p0: Vector3 = sample[0] if side == 0 else sample[2]
				var p1: Vector3 = sample[1] if side == 0 else sample[3]
				_im.surface_set_normal(Vector3.UP)
				_im.surface_set_color(Color(1.0, 1.0, 1.0, alpha))
				_im.surface_set_uv(Vector2(0.0, float(i)))
				_im.surface_add_vertex(p0)
				_im.surface_set_color(Color(1.0, 1.0, 1.0, alpha))
				_im.surface_set_uv(Vector2(1.0, float(i)))
				_im.surface_add_vertex(p1)
			_im.surface_end()
