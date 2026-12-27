extends RefCounted
# Sitting on a board: the thwart of a boat, a doorstep, a bench. Nothing here
# knows how tall anybody is. The bones say how long thigh and shin are, the skin
# says how thick, the model says where the board ends and what is under the feet.
# Then the legs are laid: the back of the thighs on the wood, the knees past its
# front edge, the shins before it, the soles down, or hanging free if they are
# too short to reach.
#
# Everybody's own frame: +z is where they look, +y is up.
const LEGS=[["mixamorig_LeftUpLeg","mixamorig_LeftLeg","mixamorig_LeftFoot","mixamorig_LeftToeBase"],["mixamorig_RightUpLeg","mixamorig_RightLeg","mixamorig_RightFoot","mixamorig_RightToeBase"]]
# Legs leave a board straight ahead or a little to the side. Who looks farther
# round than this turns in the waist.
const SPREAD=.35
const GRAIN=.01

static var bodies={}

# How thick and how long the legs are, in the units of the rig.
#   thigh shin   between the joints     seat calf   flesh behind these bones
#   sole         ankle above the ground toe         from ankle to toes, flat foot
static func body(rig:Skeleton3D,skin:MeshInstance3D)->Dictionary:
	if bodies.has(skin.mesh):return bodies[skin.mesh]
	var out={}
	var joints=[]
	for id in LEGS[0]+LEGS[1]+["mixamorig_Hips","mixamorig_Head"]:
		var j=rig.find_bone(id)
		if j<0:return out
		joints.append(j)
	var home=joints.map(func(j):return rig.get_bone_global_rest(j).origin)
	var up:Vector3=(home[9]-home[8]).normalized()
	var ahead:Vector3=(home[3]-home[2]+home[7]-home[6]).slide(up).normalized()
	out.thigh=(home[0].distance_to(home[1])+home[4].distance_to(home[5]))*.5
	out.shin=(home[1].distance_to(home[2])+home[5].distance_to(home[6]))*.5
	out.toe=Vector2(((home[3]-home[2]+home[7]-home[6])*.5).dot(ahead),((home[3]-home[2]+home[7]-home[6])*.5).dot(up))
	var soft={"seat":[],"calf":[]}
	var low=[INF,INF]
	var binds=skin.skin
	for s in skin.mesh.get_surface_count():
		if binds==null:break
		var all=skin.mesh.surface_get_arrays(s)
		var v:PackedVector3Array=all[Mesh.ARRAY_VERTEX]
		if all[Mesh.ARRAY_BONES]==null:continue
		var ids=all[Mesh.ARRAY_BONES]
		var much=all[Mesh.ARRAY_WEIGHTS]
		var per=ids.size()/v.size()
		var bone=[]
		var put=[]
		for i in binds.get_bind_count():
			var j=rig.find_bone(binds.get_bind_name(i)) if binds.get_bind_name(i)!=&"" else binds.get_bind_bone(i)
			bone.append(joints.find(j))
			put.append(rig.get_bone_global_rest(j)*binds.get_bind_pose(i) if j>=0 else Transform3D.IDENTITY)
		for i in v.size():
			var best=0
			for k in per:
				if much[i*per+k]>much[i*per+best]:best=k
			var j:int=bone[ids[i*per+best]]
			if j<0 or j>7:continue
			var q:Vector3=put[ids[i*per+best]]*v[i]
			var side=j/4
			if j%4>=2:
				low[side]=minf(low[side],q.dot(up))
				continue
			var a:Vector3=home[j]
			var line:Vector3=home[j+1]-a
			var k=(q-a).dot(line)/line.length_squared()
			var back=-(q-a-line*k).dot(ahead)
			if back<=.0:continue
			if j%4==0 and k>.05 and k<.65:soft.seat.append(back)
			elif j%4==1 and k>.1 and k<.7:soft.calf.append(back)
	for id in soft:
		var row=soft[id]
		row.sort()
		out[id]=row[int(row.size()*.8)] if row.size()>7 else out.thigh*(.36 if id=="seat" else .3)
	out.sole=(home[2].dot(up)-low[0]+home[6].dot(up)-low[1])*.5 if low[0]<INF and low[1]<INF else out.thigh*.45
	bodies[skin.mesh]=out
	return out

# What somebody sits on. o carries it, at = the place on the wood, in o's frame,
# meshes = what it is made of. ground(world point) = height of the land there, or null.
static func on(o:Node3D,at:Vector3,meshes:Array,ground=null)->Dictionary:
	var solids=[]
	var back=o.global_transform.affine_inverse()
	for m in meshes:
		if m.mesh==null or m.has_meta("snow"):continue
		var xf:Transform3D=back*m.global_transform
		solids.append([m.mesh.generate_triangle_mesh(),xf,xf.affine_inverse()])
	return {"node":o,"at":at,"solids":solids,"ground":ground}

# First thing below (or above, dir=1) a point of o's frame, as a height there.
static func meets(seat:Dictionary,from:Vector3,dir:float=-1.)->float:
	var best=-INF
	for row in seat.solids:
		if row[0]==null:continue
		var n:Vector3=(row[2].basis*Vector3(0,dir,0)).normalized()
		var hit=row[0].intersect_ray(row[2]*from,n)
		if !hit.is_empty():best=maxf(best,(row[1]*(hit.position as Vector3)).y*-dir)
	return best*-dir if best>-INF else -INF

# The board under somebody, along z of their own frame at one x: top, front and
# back edge, underside. {} = no wood there.
static func board(seat:Dictionary,to:Transform3D,x:float)->Dictionary:
	# to = from their frame into o's.
	var back=to.affine_inverse()
	var start:float=(back*(Vector3((to*Vector3(x,0,0)).x,seat.at.y,(to*Vector3(x,0,0)).z))).y
	var hit=func(z):
		var h=meets(seat,to*Vector3(x,start+.05,z))
		return h if h==-INF else (back*Vector3((to*Vector3(x,0,z)).x,h,(to*Vector3(x,0,z)).z)).y
	var wood=func(z):return hit.call(z)>start-.05
	var z0=.0
	for i in 60:
		z0=(i+1)/2*GRAIN*(1. if i%2 else -1.)
		if wood.call(z0):break
		if i==59:return {}
	var edge=[z0,z0]
	for e in 2:
		var d=GRAIN*(1. if e else -1.)
		for i in 60:
			if !wood.call(edge[e]+d):break
			edge[e]+=d
		for i in 5:
			d*=.5
			if wood.call(edge[e]+d):edge[e]+=d
	var tops=[]
	for i in 7:tops.append(hit.call(lerpf(edge[0],edge[1],(i+1)/8.)))
	tops.sort()
	var under=meets(seat,to*Vector3(x,tops[3]-.2,edge[1]-.012),1.)
	if under>-INF:under=(back*Vector3((to*Vector3(x,0,.0)).x,under,(to*Vector3(x,0,.0)).z)).y
	if under<tops[3]-.09 or under>tops[3]-.004:under=tops[3]-.03
	return {"top":tops[4],"back":edge[0],"front":edge[1],"under":under,"start":start}

# Height of the floor boards or the land at a place before the seat.
static func floor_at(seat:Dictionary,to:Transform3D,x:float,z:float,start:float)->float:
	var q=to*Vector3(x,start+.05,z)
	var h=meets(seat,q)
	if seat.ground!=null:
		var land:float=(seat.node.global_transform.affine_inverse()*seat.ground.call(seat.node.global_transform*q)).y
		h=maxf(h,land)
	if h==-INF:return .0
	var foot=to*Vector3(x,0,z)
	return (to.affine_inverse()*Vector3(foot.x,h,foot.z)).y

static func off(p:Vector2,a:Vector2,b:Vector2)->float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

# Where hips and ankles go. hips = both hip joints as they stand now, unit = size
# of the rig, to = from their frame into the seat's.
static func lay(seat:Dictionary,to:Transform3D,hips:Array,flesh:Dictionary,unit:float)->Dictionary:
	var boards=hips.map(func(h):return board(seat,to,h.x))
	boards=boards.filter(func(b):return !b.is_empty())
	if boards.is_empty():return {}
	# A beam under one hip that joins the bench to the table is no seat: the plank
	# is what the other hip finds.
	if boards.size()>1:
		var deep=boards.map(func(q):return q.front-q.back)
		if absf(deep[0]-deep[1])>.08:boards.remove_at(0 if deep[0]>deep[1] else 1)
	var b:Dictionary=boards[0].duplicate()
	for q in boards:
		b.top=maxf(b.top,q.top)
		b.front=maxf(b.front,q.front)
		b.back=maxf(b.back,q.back)
		b.under=minf(b.under,q.under)
	# With both hips over such a beam, the seat goes as far as the thighs are long.
	var most:float=flesh.thigh*unit*1.6
	if b.front-b.back>most:
		var middle:float=(to.affine_inverse()*seat.at).z
		b.back=maxf(b.back,middle-most*.35)
		b.front=minf(b.front,middle+most*.35)
	var T:float=flesh.thigh*unit*.985
	var L:float=flesh.shin*unit*.985
	var rt:float=flesh.seat*unit
	var rc:float=flesh.calf*unit
	var sole:float=flesh.sole*unit
	var wide:float=maxf(.02,b.front-b.back)
	var rim=Vector2(b.front,b.top)
	var rim2=Vector2(b.front,b.under)
	var best=INF
	var out={}
	var grounds={}
	for i in 7:
		var h=Vector2(b.front-wide*lerpf(.1,.75,i/6.),b.top+rt)
		var lean=.5*absf(h.x-(b.front-wide*.45))/wide
		for j in 40:
			var foot=Vector2(b.front+rc*.4+j*.02*(T+L),.0)
			var knee:Vector2
			var cost=lean
			if j<39:
				if !grounds.has(j):grounds[j]=maxf(floor_at(seat,to,hips[0].x,foot.x,b.start),floor_at(seat,to,hips[1].x,foot.x,b.start))
				foot.y=grounds[j]+sole
				var d=foot-h
				if d.length()>(T+L)*.992 or d.length()<absf(T-L)*1.03+.001:continue
				var n=d.normalized()
				var along=(T*T-L*L+d.length_squared())/(2.*d.length())
				knee=h+n*along+Vector2(-n.y,n.x)*sqrt(maxf(.0,T*T-along*along))
				cost+=.5*absf(atan2(foot.x-knee.x,knee.y-foot.y))+.4*absf(atan2(knee.y-h.y,knee.x-h.x))
			else:
				# Too short for the floor: they swing.
				knee=h+Vector2(T,0)
				foot=knee+Vector2(sin(.12),-cos(.12))*L
				if foot.y-sole<floor_at(seat,to,hips[0].x,foot.x,b.start)-.001:continue
				cost+=.45
			var pinch=maxf(.0,rt*.93-off(rim,h,knee))/rt+maxf(.0,rc-minf(off(rim,knee,foot),off(rim2,knee,foot)))/rc
			if knee.x<b.front:pinch+=1.
			cost+=pinch*6.
			if cost<best:
				best=cost
				out={"hip":h,"knee":knee,"foot":foot,"free":j==39,"board":b,"cost":cost,"pinch":pinch}
	if out.is_empty():return out
	# One foot may stand on the beam of a table and the other beside it.
	out.feet=[out.foot,out.foot]
	if out.free:return out
	for i in 2:
		var foot:Vector2=out.foot
		for again in 3:
			var y=maxf(floor_at(seat,to,hips[i].x,foot.x,b.start)+sole,out.knee.y-L)
			var ahead=sqrt(maxf(.0,L*L-(out.knee.y-y)*(out.knee.y-y)))
			var next=Vector2(maxf(out.knee.x+ahead,b.front+rc),y)
			if foot.y-next.y<.012:break
			foot=next
		out.feet[i]=foot
	return out

# --- on the knees ------------------------------------------------------------
# The skin that can touch the ground when somebody kneels, few points for each
# leg: "knee" = the front of the knee and of the shin below it, "foot" = the boot.
# Every point: [[bone, place in that bone's frame, weight], ...]
static var skins={}

static func contacts(rig:Skeleton3D,skin:MeshInstance3D)->Dictionary:
	if skins.has(skin.mesh):return skins[skin.mesh]
	var out={}
	var binds=skin.skin
	if binds==null:return out
	var joints=[]
	for id in LEGS[0]+LEGS[1]+["mixamorig_Hips","mixamorig_Head"]:
		joints.append(rig.find_bone(id))
		if joints[-1]<0:return out
	var home=joints.map(func(j):return rig.get_bone_global_rest(j).origin)
	var up:Vector3=(home[9]-home[8]).normalized()
	var ahead:Vector3=(home[3]-home[2]+home[7]-home[6]).slide(up).normalized()
	var groups=[]
	for i in 8:groups.append([])
	for s in skin.mesh.get_surface_count():
		var all=skin.mesh.surface_get_arrays(s)
		var v:PackedVector3Array=all[Mesh.ARRAY_VERTEX]
		if all[Mesh.ARRAY_BONES]==null:continue
		var ids=all[Mesh.ARRAY_BONES]
		var much=all[Mesh.ARRAY_WEIGHTS]
		var per=ids.size()/v.size()
		var bone=[]
		for i in binds.get_bind_count():bone.append(rig.find_bone(binds.get_bind_name(i)) if binds.get_bind_name(i)!=&"" else binds.get_bind_bone(i))
		for i in v.size():
			var best=0
			for k in per:
				if much[i*per+k]>much[i*per+best]:best=k
			var j:int=joints.find(bone[ids[i*per+best]])
			if j<0 or j>7:continue
			var part=j%4
			var row=[]
			var q=Vector3.ZERO
			for k in per:
				var m:float=much[i*per+k]
				var b:int=ids[i*per+k]
				if m<=.01 or bone[b]<0:continue
				row.append([bone[b],binds.get_bind_pose(b)*v[i],m])
				q+=rig.get_bone_global_rest(bone[b])*row[-1][1]*m
			# Not the end of the thigh: the hem of a tunic moves with that, and a hem
			# may lie on the sand.
			if part==0:continue
			if part==1:
				var line:Vector3=home[j+1]-home[j]
				if (q-home[j]).dot(line)/line.length_squared()>.45:continue
			groups[(j/4)*4+mini(part,2)].append([q,row])
	for side in 2:
		var knee=[]
		var foot=[]
		for part in [1,2]:
			var from=groups[side*4+part]
			if from.is_empty():return {}
			var used={}
			for i in 40:
				var y=1.-2.*(i+.5)/40.
				var a=i*2.399963
				var dir=up*y+ahead*cos(a)*sqrt(1.-y*y)+up.cross(ahead)*sin(a)*sqrt(1.-y*y)
				# A knee touches with its front.
				if part<2 and dir.dot(ahead)<-.1:continue
				var pick=0
				var far=-INF
				for n in from.size():
					var d:float=from[n][0].dot(dir)
					if d>far:
						far=d
						pick=n
				used[pick]=true
			for n in used:(foot if part==2 else knee).append(from[n][1])
		out["lr"[side]]={"knee":knee,"foot":foot}
	skins[skin.mesh]=out
	return out

# The lowest of these points, as a height in the frame that "into" leads to.
static func lowest(rig:Skeleton3D,into:Transform3D,points:Array,seen:Dictionary)->float:
	var low=INF
	for row in points:
		var y=.0
		for q in row:
			if !seen.has(q[0]):seen[q[0]]=into*rig.get_bone_global_pose(q[0])
			y+=(seen[q[0]]*(q[1] as Vector3)).y*q[2]
		low=minf(low,y)
	return low
