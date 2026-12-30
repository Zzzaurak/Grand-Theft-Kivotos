extends Node3D
## Five short phrases above the eastern channel. The shell, branching trails
## and glints live in full 3D, so a boat or a reflection sees the reverse side.
const INK := preload("res://src/world/hanabi.gdshader")
const PERIOD := 35.0
const DOWNBEAT := 105.0
const LIFT := 1.62
const FADE := 3.96
# Seconds from the first wide shot, X/Y/Z over the river, plume family, roll.
# Leave the west bank clear for the Sanctum ray after the last return.
const CUES := [
	[1.79,Vector3(146,126,-126),0,.21],
	[3.40,Vector3(331,164,-135),1,1.42],
	[6.48,Vector3(412,151,-132),0,1.99],
	[6.94,Vector3(144,158,-128),1,2.68],
	[7.43,Vector3(284,212,-131),2,.18],
]
const PATTERNS := [
	# sky-blue bell, dark pink heart, champagne sparks
	["23e3ff","516aff","ffbe88",59.,110],
	["ff255a","ff7750","ffbb36",64.,126],
	["ff9527","ff4e58","4bffff",110.,184]
]
static var atlas: Array[ArrayMesh]=[]
var ribbons: Array[MeshInstance3D]=[]
var _ink := ShaderMaterial.new()
var _vertices := PackedVector3Array()
var _st := PackedVector2Array()
var _life := PackedVector2Array()
var _color := PackedColorArray()
var _faces := PackedInt32Array()

static func strength(hour: float) -> float:
	var phase := fposmod(hour-18.,24.)
	return smoothstep(1.78,2.53,phase)*(1.-smoothstep(5.81,6.39,phase))

static func age(clock: float, cue: float) -> float:
	return fposmod(clock-DOWNBEAT-cue+LIFT,PERIOD)-LIFT

func _strip(velocity: Vector3, delay: float, kind: int, tone: Color, segments: int) -> void:
	var base := _vertices.size()
	for j in segments+1:
		for signum in [-1.,1.]:
			_vertices.append(velocity)
			_st.append(Vector2(float(j)/segments,signum))
			_life.append(Vector2(delay,kind))
			_color.append(tone.srgb_to_linear())
		if j>0:
			var a := base+(j-1)*2
			_faces.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))

func _head(v: Vector3, phase: float, ink: Color, index: int) -> void:
	_strip(v,phase,0,ink,10)
	_strip(v,phase,1,ink,1)
	if index%3==0:
		_strip(v,phase,2,ink,1)

func _shape(pattern: int) -> ArrayMesh:
	_vertices.clear()
	_st.clear()
	_life.clear()
	_color.clear()
	_faces.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed=82+131*pattern
	var swatch: Array=PATTERNS[pattern]
	var reach: float=swatch[3]
	var n: int=swatch[4]
	# A golden-angle shell prevents the spokes from stacking in side views.
	# The shorter inner corolla opens a few frames after the first one.
	for i in n:
		var y := (i+.5)*2./float(n)-1.
		var a := i*2.399963+.53
		var side := sqrt(maxf(.0,1.-y*y))
		var axis := Vector3(side*cos(a),y,side*sin(a))
		var power := reach*rng.randf_range(.94,1.12)
		var dye := Color(swatch[0 if i%5 else 1])
		_head(axis*power,rng.randf(),dye,i)
		if i%2==0:
			var twist := axis.rotated(Vector3.UP,.40)
			_head(twist*power*rng.randf_range(.39,.61),1.12+rng.randf(),Color(swatch[1]),i+1)
	# A tilted orbit around the peony echoes the rings of the tower.
	var count := 96 if pattern==2 else 54
	for j in count:
		var a := TAU*j/count
		var v := Vector3(cos(a),.023*sin(4.*a),sin(a)).rotated(Vector3.RIGHT,.56)
		_head(v*reach*1.23,rng.randf()*.23+2.2,Color(swatch[2]),j)
	_strip(Vector3.ZERO,.0,3,Color("ffbc56"),16)
	_strip(Vector3.ZERO,.0,4,Color("ffd09a"),1)
	_strip(Vector3.ZERO,reach,5,Color(swatch[0]),1)
	var source := []
	source.resize(Mesh.ARRAY_MAX)
	source[Mesh.ARRAY_VERTEX]=_vertices
	source[Mesh.ARRAY_TEX_UV]=_st
	source[Mesh.ARRAY_TEX_UV2]=_life
	source[Mesh.ARRAY_COLOR]=_color
	source[Mesh.ARRAY_INDEX]=_faces
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source)
	model.custom_aabb=AABB(Vector3(-147,-265,-147),Vector3(294,414,294))
	return model

func build() -> void:
	name="SummerFireworks"
	if DisplayServer.get_name()=="headless": return
	if atlas.is_empty():
		for i in PATTERNS.size(): atlas.append(_shape(i))
	_ink.shader=INK
	_ink.set_shader_parameter("veil",preload("res://assets/world/pigment.png"))
	_ink.render_priority=1
	for row in CUES:
		var shell := MeshInstance3D.new()
		shell.name="Bloom"+str(ribbons.size())
		shell.mesh=atlas[row[2]]
		shell.position=row[1]
		shell.rotation.y=row[3]
		shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.material_override=_ink
		shell.visible=false
		add_child(shell)
		ribbons.append(shell)

func show_at(clock: float, hour: float) -> void:
	var power := strength(hour)
	visible=power>.0001
	if not visible: return
	for i in ribbons.size():
		var t := age(clock,CUES[i][0])
		var shell := ribbons[i]
		shell.visible=t<FADE
		if shell.visible:
			shell.set_instance_shader_parameter("age",t)
			shell.set_instance_shader_parameter("radiance",power)
