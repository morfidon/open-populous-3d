extends RefCounted
# Sitting on the ground. The pose only says how somebody sits; where the seat
# and the two boots end is measured on the skin of this very body, so that all
# three lie on the land as it is there. cinema_cast.gd calls lay() for every
# pose with the knees above the hips.
const LEGS=[["LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase"],["RightUpLeg","RightLeg","RightFoot","RightToeBase"]]
# Cloth under a seat and a heel in the sand.
const SINK=.012
# mesh -> {"seat","l","r": points that can touch, "toe": ankle to toes, sole flat}
# Every point: [[bone, place in that bone's frame, weight], ...]
static var skins={}

static func skin_of(who)->MeshInstance3D:
	for m in who.meshes:
		if is_instance_valid(m) and m is MeshInstance3D and m.skin!=null:return m
	return null

static func points(rig:Skeleton3D,m:MeshInstance3D)->Dictionary:
	if m==null:return {}
	if skins.has(m.mesh):return skins[m.mesh]
	var out={}
	skins[m.mesh]=out
	var joints=[]
	for id in LEGS[0]+LEGS[1]+["Hips","Head"]:
		joints.append(rig.find_bone("mixamorig_"+id))
		if joints[-1]<0:return out
	var home=joints.map(func(j):return rig.get_bone_global_rest(j).origin)
	var up:Vector3=(home[9]-home[8]).normalized()
	var step:Vector3=(home[3]-home[2]+home[7]-home[6])*.5
	var ahead:Vector3=step.slide(up).normalized()
	out.toe=Vector2(step.dot(ahead),step.dot(up))
	var groups={"seat":[],"l":[],"r":[]}
	var binds=m.skin
	for s in m.mesh.get_surface_count():
		var all=m.mesh.surface_get_arrays(s)
		if all[Mesh.ARRAY_BONES]==null:continue
		var v:PackedVector3Array=all[Mesh.ARRAY_VERTEX]
		var ids=all[Mesh.ARRAY_BONES]
		var much=all[Mesh.ARRAY_WEIGHTS]
		var per=ids.size()/v.size()
		var bone=[]
		for i in binds.get_bind_count():bone.append(rig.find_bone(binds.get_bind_name(i)) if binds.get_bind_name(i)!=&"" else binds.get_bind_bone(i))
		for i in v.size():
			var row=[]
			var q=Vector3.ZERO
			var best=[-1,.0]
			for k in per:
				var part:float=much[i*per+k]
				var b:int=ids[i*per+k]
				if part<=.01 or bone[b]<0:continue
				row.append([bone[b],binds.get_bind_pose(b)*v[i],part])
				q+=rig.get_bone_global_rest(bone[b])*row[-1][1]*part
				if part>best[1]:best=[bone[b],part]
			var j=joints.find(best[0])
			if j<0:continue
			if j<8 and j%4>=2:groups["l" if j<4 else "r"].append([q,row])
			elif j==8 and (q-home[8]).dot(up)<.0:groups.seat.append([q,row])
			elif j%4==0:
				# The upper half of the thigh is still what one sits on.
				var line:Vector3=home[j+1]-home[j]
				if (q-home[j]).dot(line)<.45*line.length_squared():groups.seat.append([q,row])
	for id in groups:
		var used={}
		for i in 40:
			# Only what can be underneath: the lower half, and a little of the back.
			var y=.2-1.2*(i+.5)/40.
			var a=i*2.399963
			var dir=up*y+ahead*cos(a)*sqrt(1.-y*y)+up.cross(ahead)*sin(a)*sqrt(1.-y*y)
			var pick=-1
			var far=-INF
			for n in groups[id].size():
				var d:float=groups[id][n][0].dot(dir)
				if d>far:
					far=d
					pick=n
			if pick>=0:used[pick]=true
		out[id]=used.keys().map(func(n):return groups[id][n][1])
	return out

# Metres of air under the lowest of these points, on the land that is there.
# flat = no land: the plane somebody's own frame stands on.
static func air(who,pts:Array,flat:bool=false)->float:
	var to:Transform3D=who.node.global_transform.affine_inverse()*who.rig.global_transform
	var seen={}
	var low=INF
	var at=Vector3.ZERO
	for row in pts:
		var q=Vector3.ZERO
		for part in row:
			if !seen.has(part[0]):seen[part[0]]=to*who.rig.get_bone_global_pose(part[0])
			q+=(seen[part[0]]*(part[1] as Vector3))*part[2]
		if q.y<low:
			low=q.y
			at=q
	if flat or low==INF:return low
	var w=who.c.w
	at=who.node.global_transform*at
	return at.length()-w.R-maxf(.0,w.altitude(w.coords(at)))

# Seat down, soles down. k = how much of the body sits already.
static func lay(who,k:float):
	var pts=points(who.rig,skin_of(who))
	if pts.is_empty() or pts.seat.is_empty() or pts.l.is_empty() or pts.r.is_empty() or !who.limbs.has("lt") or !who.limbs.has("rt"):return
	var flat:bool=who.boat!=null or absf(who.lift)>.02
	var rig=who.rig
	who.model.position.y-=(air(who,pts.seat,flat)+SINK)*k
	var unit:float=who.into.basis.y.length()
	for side in ["l","r"]:
		var toe=who.limbs[side+"t"]
		var out:Vector3=who.across*toe[2]
		who.aim(toe[0],toe[1],out*.12*pts.toe.x+who.up*pts.toe.y+who.front*pts.toe.x,k)
		var shin=who.limbs[side+"l"]
		for again in 3:
			var miss=(air(who,pts[side],flat)+SINK*.5)*k
			if absf(miss)<.002:break
			var line:Vector3=rig.get_bone_global_pose(shin[1]).origin-rig.get_bone_global_pose(shin[0]).origin
			var way=line.normalized()
			var y=way.dot(who.up)
			var rest:Vector3=way-who.up*y
			if rest.length()<.05:break
			y=clampf(y-miss/(line.length()*unit),-.97,.3)
			who.aim(shin[0],shin[1],rest.normalized()*sqrt(1.-y*y)+who.up*y,1.)
			who.aim(toe[0],toe[1],out*.12*pts.toe.x+who.up*pts.toe.y+who.front*pts.toe.x,k)
