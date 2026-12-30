extends Node3D
## Groves near the first mountain ridge. The same crown is grown at multiple
## heights, always in world space, never on a card looking at the camera.
const Paint := preload("res://src/world/CityPaint.gd")
const ZONE := 152.
const DYES := [Color(.64,.88,1.),Color(.76,.86,.73),Color(.66,.73,.91),
	Color(1.,1.,.85),Color(.56,.83,.84),Color(.9,.96,.94)]
static var specimen: ArrayMesh
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _tones := PackedColorArray()
var _indices := PackedInt32Array()

func _vertex(pos: Vector3,n: Vector3,tint: Color) -> int:
	_points.append(pos)
	_normals.append(n.normalized())
	_tones.append(tint.srgb_to_linear())
	return _points.size()-1

func _fan(at: Vector3,radius: Vector3,phase: float,tint: Color,n: int) -> void:
	var top := _vertex(at+Vector3(.13,radius.y,0),Vector3.UP,tint.lightened(.31))
	var base := _vertex(at-Vector3(.03,radius.y*.79,0),Vector3.DOWN,tint.darkened(.49))
	for k in n:
		var theta := TAU*k/n+phase
		var dir := Vector3(cos(theta),0,sin(theta))
		var r := 1.+sin(k*32.45+phase)*.117
		_vertex(at+radius*(dir*r*.81+Vector3.UP*(.53+.12*sin(2.81*k))),dir+Vector3.UP*.87,tint.lightened(.134))
		_vertex(at+radius*(dir*r-Vector3.UP*(.19+.11*cos(4.13*k))),dir-Vector3.UP*.39,tint.darkened(.162))
	for k in n:
		var a := base+1+k*2
		var b := base+1+(k+1)%n*2
		_indices.append_array(PackedInt32Array([top,a,b, a,a+1,b, b,a+1,b+1, base,b+1,a+1]))

func _specimen() -> ArrayMesh:
	if specimen: return specimen
	_fan(Vector3(.03,1.29,0),Vector3(.25,2.223,.21),.14,Color("61464c"),5)
	for i in 4:
		var a := .63+1.571*i
		var half_width := 1.79+cos(1.52*i)*.21
		var root := Vector3(1.08*cos(a),2.87+i*.25,sin(a))
		_fan(root,Vector3(half_width,1.68,1.65),a,Color("43aa81") if i%2 else Color("4fb198"),7)
	_fan(Vector3(.13,4.29,.37),Vector3(1.89,1.97,2.03),.586,Color("89c25d"),8)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_points
	arrays[Mesh.ARRAY_NORMAL]=_normals
	arrays[Mesh.ARRAY_COLOR]=_tones
	arrays[Mesh.ARRAY_INDEX]=_indices
	specimen=ArrayMesh.new()
	specimen.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	specimen.surface_set_material(0,Paint.swatch("Harbour_Tree",Color.WHITE))
	return specimen

func grow(rows: Array) -> void:
	if DisplayServer.get_name()=="headless": return
	var patches := {}
	for row in rows:
		var cell := Vector2i(floori(row[0]/ZONE),floori(row[2]/ZONE))
		if not patches.has(cell): patches[cell]=[]
		patches[cell].append(row)
	for key: Vector2i in patches:
		var group := MultiMeshInstance3D.new()
		var cloud := MultiMesh.new()
		group.name="Grove_%s_%s"%[key.x,key.y]
		cloud.transform_format=MultiMesh.TRANSFORM_3D
		cloud.use_colors=true
		cloud.mesh=_specimen()
		var patch: Array=patches[key]
		cloud.instance_count=patch.size()
		for i in patch.size():
			var tree: Array=patch[i]
			var size: float=tree[3]
			var pose := Basis(Vector3.UP,i*2.397).scaled(Vector3(1.,1.+.19*cos(5.1*i),.91)*size)
			cloud.set_instance_transform(i,Transform3D(pose,Vector3(tree[0],tree[1]-.014,tree[2])))
			cloud.set_instance_color(i,DYES[i%DYES.size()])
		group.multimesh=cloud
		group.layers=2
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.extra_cull_margin=.36
		add_child(group)
