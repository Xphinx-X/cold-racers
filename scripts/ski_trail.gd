extends MeshInstance3D
class_name SkiTrail

## Two thin ski tracks pressed into the snow behind the player. Rebuilds an
## ImmediateMesh ribbon from recent grounded positions.

const MAX_POINTS := 120
const SAMPLE_DISTANCE := 0.7

var _segments: Array = []  # each entry: Array of [left ski pair, right ski pair]
var _im: ImmediateMesh
var _mat: StandardMaterial3D

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_im = ImmediateMesh.new()
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.62, 0.73, 0.88)
	_mat.roughness = 0.95
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
		if _segments.size() > 12:
			_segments.pop_front()

func _rebuild() -> void:
	_im.clear_surfaces()
	for seg in _segments:
		if seg.size() < 2:
			continue
		for side in range(2):
			_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
			for sample in seg:
				_im.surface_set_normal(Vector3.UP)
				if side == 0:
					_im.surface_add_vertex(sample[0])
					_im.surface_add_vertex(sample[1])
				else:
					_im.surface_add_vertex(sample[2])
					_im.surface_add_vertex(sample[3])
			_im.surface_end()
