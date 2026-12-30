extends Node3D
## The two straights on Millennium campus and their two 36 m returns form one
## continuous guideway. A car spans its own chord instead of pivoting as a train.
const Skyloop = preload("res://src/world/Skyloop.gd")
const STRAIGHT := 152.
const BEND := PI*36.
const PERIOD := (STRAIGHT+BEND)*2
const SPEED := 15.
const SPACING := 6.39
const BASE := 11.57
const PICKUP := 1.94
var cars: Array[Node3D] = []
var trucks: Array[Node3D] = []
var axles: Array[Node3D] = []
var bellows: Array[Node3D] = []

static func rail(s: float) -> Vector3:
	var d := fposmod(s,PERIOD)
	var signum := 1.
	if d>=STRAIGHT+BEND:
		d -= STRAIGHT+BEND
		signum = -1.
	if d<=STRAIGHT:
		return Vector3(signum*(d-76),BASE,-signum*36)
	var a := (d-STRAIGHT)/36.
	return Vector3(signum*(76+36*sin(a)),BASE,-signum*36*cos(a))

static func run_at(elapsed: float, car := 0) -> float:
	return SPEED*elapsed+276.-car*SPACING

static func pose(elapsed: float, car := 0) -> Transform3D:
	var d := run_at(elapsed,car)
	var begin := rail(d-1.94)
	var end := rail(d+1.94)
	var f := begin.direction_to(end)
	return Transform3D(Basis(Vector3.UP.cross(f),Vector3.UP,f),begin.lerp(end,.5))

func animate(elapsed: float) -> void:
	# Absolute phase keeps scrubbing and frame-step export deterministic.
	for i in cars.size():
		var car := cars[i]
		car.transform = pose(elapsed,i)
		for j in 2:
			var truck := trucks[2*i+j]
			var d := run_at(elapsed,i)+truck.position.z
			var tangent := rail(d-.06).direction_to(rail(d+.06))
			var heading := car.basis.transposed()*tangent
			truck.rotation.y = atan2(heading.x,heading.z)
		if i:
			var front := car.transform
			var previous := cars[i-1].transform
			var a := front.origin+front.basis.z*Skyloop.END
			var b := previous.origin-previous.basis.z*Skyloop.END
			var forward := a.direction_to(b)
			bellows[i-1].transform=Transform3D(Basis(Vector3.UP.cross(forward),Vector3.UP,forward),a.lerp(b,.5))
	var turn := fposmod(SPEED*elapsed/Skyloop.WHEEL,TAU)
	for axle in axles:
		axle.rotation.x=turn

func _part(id: int,title: String,parent: Node3D,point: Vector3) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name=title
	piece.mesh=Skyloop.piece(id)
	piece.position=point
	parent.add_child(piece)
	return piece

func _ready() -> void:
	for i in 4:
		var car:=_part(i,"M1_%02d"%(i+1),self,Vector3.ZERO)
		cars.append(car)
		for j in 2:
			var z:=PICKUP if j else -PICKUP
			var truck:=_part(4,"Truck"+str(j),car,Vector3(0.,0.,z))
			trucks.append(truck)
			for k in 2:
				var pos:=Vector3(0.,Skyloop.AXLE_Y,Skyloop.AXLE_Z if k else -Skyloop.AXLE_Z)
				axles.append(_part(5,"Axle"+str(k),truck,pos))
		if i:
			bellows.append(_part(6,"Joint"+str(i),self,Vector3.ZERO))
	animate(0.)
