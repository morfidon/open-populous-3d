extends RefCounted

# Where a kneeling stone lights up: its eyes, a mouth, a door, a gem.
#
# One row for every model of vigil_view.ART. "box" is the size of the mesh the
# eyes were measured on. When another model is put under the same name its size
# no longer fits, and the stone glows without eyes until its row is measured
# again. An eye is Vector4(x, y, z, size) in metres of the .glb: x to the
# right as the camera sees the face, y up from the model's zero, z towards the
# viewer, size about the radius of the iris. Up to eight. Each eye is its own row,
# so a crooked face is fine.
const MOST=8
const TABLE={
	"stonehead":{"box":Vector3(2.265,2.730,2.044),"eyes":[
		Vector4(-.25,2.07,.414,.085),Vector4(.25,2.07,.418,.085)]},
	"totem":{"box":Vector3(1.664,2.950,1.536),"eyes":[
		Vector4(-.075,2.684,.385,.055),Vector4(.141,2.694,.352,.055),
		Vector4(-.10,1.78,.416,.075),Vector4(.144,1.78,.403,.075),
		Vector4(-.153,1.0,.461,.055),Vector4(.188,1.0,.446,.055)]},
	# Hollow: a fire somewhere inside the door, and the round mouth of the mask.
	"songhouse":{"box":Vector3(3.044,2.530,3.607),"eyes":[
		Vector4(.0,.45,.35,.19),Vector4(.0,.98,1.0,.08),Vector4(.0,1.33,1.114,.09)]},
	# The two eyes under the brow feathers, then the three gems on the pillar.
	"ravenstone":{"box":Vector3(1.142,1.940,1.174),"eyes":[
		Vector4(-.208,1.606,.238,.05),Vector4(-.005,1.609,.305,.05),
		Vector4(-.09,.98,.321,.06),Vector4(-.09,1.09,.295,.03),Vector4(-.09,.87,.322,.03)]},
	# No face: the gold spiral.
	"needle":{"box":Vector3(1.007,2.300,.964),"eyes":[Vector4(.19,1.35,.158,.10)]}
}

# The Song House is hollow. A lamp inside it lights the walls that show through
# the door: where it stands and how far it reaches. PORCH: what falls outside.
const DOOR={"songhouse":Vector4(.0,.40,-.45,1.35)}
const PORCH={"songhouse":Vector3(.0,.55,1.62)}

# How far the foot reaches near the ground, in metres of the .glb: the ground
# round it is worn out to there. Counted where most of it is, not at a lone step.
static func girth(_model,mesh)->float:
	var box=mesh.mesh.get_aabb()
	var far=PackedFloat32Array()
	for q in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if q.y<box.position.y+box.size.y*.12:far.append(Vector2(q.x,q.z).length())
	if far.is_empty():return box.size.x*.5
	far.sort()
	return far[int(far.size()*.85)]

static func fits(model,size):
	return TABLE.has(model) and TABLE[model].box.distance_to(size)<.03

static func eyes(model,size):
	if fits(model,size):return PackedVector4Array(TABLE[model].eyes)
	if TABLE.has(model):print("VIGIL eyes of ",model," were measured on ",TABLE[model].box,", this one is ",size,". See vigil_faces.gd")
	return PackedVector4Array()
