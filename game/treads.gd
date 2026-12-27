extends RefCounted
# Prints lie where soles stand. The simulation only says that somebody has gone
# far enough for the next step (globe.gd, foot). Here, after every clip, rig and
# place of the frame is final, the drawn sole itself is looked up, and the moment
# it stands still on the ground its place and direction go into the snow.
# Pictures only: nothing here is asked by the rules, nothing is saved but prints.
const STEP=.461       # metres from one foot to the other in a man's run
const LOW=.05         # a sole higher than this over the ground carries nobody
const STILL=.30       # metres a second a standing sole may slide
const CALM=.12       # below this it stands
const SEEN=20.         # farther from the lens than this nobody can tell: reckoned
const MANY=72         # feet watched at once; in a great battle the rest is reckoned
const PATIENCE=1.5    # seconds to wait for a foot to come down
var g
var w
var late
var waiting={}        # model id -> [figure, model, seconds, where it was asked, soles a frame ago, body then, left and right print to settle]
var down={}           # model id -> [left print, right print, where it stood]
var turn=0
var trunk=Vector3.ZERO # where the last body asked for its soles is drawn
var missed=0          # steps pressed by reckoning, because no frame showed them

class Late extends Node:
	var owner0
	func _process(dt):owner0.after(dt)

func _init(game,world):
	g=game
	w=world
	late=Late.new()
	late.name="Treads"
	late.owner0=self
	# After every clip and every hand that moves people, before the picture.
	late.process_priority=2000
	late.process_mode=Node.PROCESS_MODE_ALWAYS
	g.board.add_child(late)

func finish():
	if is_instance_valid(late):
		late.owner0=null
		late.set_process(false)
		late.queue_free()
	waiting.clear()

# --- the sole of a body -------------------------------------------------------------
# Heel and tip of both shoes in the mesh, each with the joint that carries it. The
# tip hangs on the toes, so a rolling foot is seen rolling.
static var shoes={}
static func shoe(rig:Skeleton3D,mesh:MeshInstance3D)->Array:
	var skin:Skin=mesh.skin
	if shoes.has(skin):return shoes[skin]
	var out=[]
	var data=mesh.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ids=data[Mesh.ARRAY_BONES]
	var much=data[Mesh.ARRAY_WEIGHTS]
	var per:int=ids.size()/v.size()
	var bone=[]
	for i in skin.get_bind_count():bone.append(rig.find_bone(skin.get_bind_name(i)) if skin.get_bind_name(i)!=&"" else skin.get_bind_bone(i))
	var low=INF
	for p in v:low=minf(low,p.y)
	var spots=[[],[]]
	var mine=[]
	for side in ["Left","Right"]:mine.append([rig.find_bone("mixamorig_"+side+"Foot"),rig.find_bone("mixamorig_"+side+"ToeBase")])
	for i in v.size():
		if v[i].y>low+.03:continue
		for side in 2:
			var held=.0
			for k in per:
				if bone[ids[i*per+k]] in mine[side]:held+=much[i*per+k]
			if held>.85:spots[side].append(v[i])
	for side in 2:
		if spots[side].is_empty() or -1 in mine[side]:
			shoes[skin]=[]
			return []
		var a=INF
		var b=-INF
		var under=INF
		for p in spots[side]:
			a=minf(a,p.z)
			b=maxf(b,p.z)
			under=minf(under,p.y)
		# The line down the middle of the shoe, from its two ends.
		var ends=[Vector2.ZERO,Vector2.ZERO]
		for p in spots[side]:
			if p.z<a+(b-a)*.25:ends[0]+=Vector2(p.x,1.)
			elif p.z>b-(b-a)*.25:ends[1]+=Vector2(p.x,1.)
		for e in 2:
			var joint:int=mine[side][e]
			var at=Vector3(ends[e].x/maxf(1.,ends[e].y),under,a if e==0 else b)
			var bind=bone.find(joint)
			out.append([joint,skin.get_bind_pose(bind)*at if bind>=0 else at,at])
	shoes[skin]=out
	return out

# The same four points in every baked pose of the crowd, whose rigs do not move.
static func strip(bank)->Dictionary:
	var points=shoe(bank.rig,bank.o.body)
	var out={}
	if points.is_empty():return out
	var wide:int=bank.data.size()/maxi(1,bank.rows)
	for label in bank.clips:
		var clip=bank.clips[label]
		# Who stands about keeps his feet where they are.
		var count:int=1 if label.begins_with("idle") else clip.count
		var row:=PackedVector3Array()
		for i in count:
			for p in points:
				var k:int=(clip.start+i)*wide+p[0]*12
				var d:PackedFloat32Array=bank.data.slice(k,k+12)
				var at:Vector3=p[2]
				row.append(Vector3(d[0]*at.x+d[1]*at.y+d[2]*at.z+d[3],d[4]*at.x+d[5]*at.y+d[6]*at.z+d[7],d[8]*at.x+d[9]*at.y+d[10]*at.z+d[11]))
		out[label]=row
	return out

# Heel and tip, left and right, in the world as they are drawn now. [] = not known.
func soles(figure,model)->Array:
	var crowd=g.crowd if figure is Dictionary else null
	var r=crowd.by_id.get(figure.get("id",-1)) if crowd else null
	if r:
		# A pose between two clips lasts a tenth of a second: wait for its end.
		if crowd.clock-r.began<r.fade or !crowd.banks[r.role].get("soles",{}).has(r.label):return []
		var row:PackedVector3Array=crowd.banks[r.role].soles[r.label]
		var many:int=row.size()/4
		var at:float=crowd.moment(r)*r.clip.fps if many>1 else .0
		var a:int=clampi(floori(at),0,many-1)
		var b:int=mini(a+1,many-1)
		var k:float=clampf(at-a,.0,1.)
		var t:PackedFloat32Array=crowd.table
		var i:int=r.slot*crowd.WIDE
		var o:=Vector3(t[i+3],t[i+7],t[i+11])
		trunk=o
		var x:=Vector3(t[i],t[i+4],t[i+8])
		var y:=Vector3(t[i+1],t[i+5],t[i+9])
		var z:=Vector3(t[i+2],t[i+6],t[i+10])
		var out=[]
		for j in 4:
			var p:Vector3=row[a*4+j].lerp(row[b*4+j],k)
			out.append(o+x*p.x+y*p.y+z*p.z)
		return out
	if !model.has_meta("tread"):
		var rigs=model.find_children("*","Skeleton3D",true,false)
		var skins=model.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.skin!=null)
		model.set_meta("tread",[rigs[0],shoe(rigs[0],skins[0])] if rigs.size()==1 and !skins.is_empty() else [null,[]])
	var own=model.get_meta("tread")
	if own[1].is_empty() or !model.is_visible_in_tree():return []
	var rig:Skeleton3D=own[0]
	var place:Transform3D=rig.global_transform
	trunk=place.origin
	var out=[]
	for p in own[1]:out.append(place*(rig.get_bone_global_pose(p[0])*p[1]))
	return out

# --- who steps ----------------------------------------------------------------------
static func model_of(figure):
	return figure.get("model") if figure.get("model")!=null else figure.get("o")

# Somebody has come far enough for a step. False: no frame showed the last one, so
# the caller reckons it. That is a battle run ahead without a picture.
func ask(u)->bool:
	var model=model_of(u)
	if !is_instance_valid(model):return false
	var id=model.get_instance_id()
	var row=waiting.get(id)
	if !row and (waiting.size()>=MANY or w.spot(u.p).distance_squared_to(g.cam.global_position)>SEEN*SEEN):return false
	if row and row[3].distance_to(u.p)>STEP*.9:
		row[2]=.0
		row[3]=u.p
		missed+=1
		return false
	if !row:waiting[id]=[u,model,.0,u.p,[],Vector3.ZERO,false,false]
	return true

func settled(u)->bool:
	return !u.moving and u.hp>.0 and !u.ship and !u.garrison and !u.ragdoll and u.air<=.0 and u.drown<=.0 and u.debark<=.0 and !u.home_phase and u.role!="echo"

func after(dt:float):
	if g.world!=w or g.state=="pause" or g.climate.state.z<=.32 or dt<=.0:
		if !waiting.is_empty():waiting.clear()
		return
	if g.cinema and g.cinema.on_stage():
		turn+=1
		for a in g.cinema.actors:
			if !is_instance_valid(a.node) or a.hidden or a.boat!=null or a.lift>.05:continue
			var id=a.model.get_instance_id()
			if waiting.has(id):continue
			if !a.moving:
				var was=down.get(id)
				if was and was[2].distance_to(a.p)<.05 and (turn+a.serial)%8:continue
			waiting[id]=[a,a.model,.0,a.p,[],Vector3.ZERO,false,false]
	elif g.state!="play":return
	elif !g.units.is_empty():
		# Whoever stands somewhere new stands in prints of their own.
		var n:int=g.units.size()
		for i in ceili(n/24.):
			turn=(turn+1)%n
			var u:Dictionary=g.units[turn]
			if !settled(u) or !is_instance_valid(u.model):continue
			var id=u.model.get_instance_id()
			var was=down.get(id)
			if waiting.has(id) or (was and was[2].distance_squared_to(u.p)<.0049):continue
			waiting[id]=[u,u.model,.0,u.p,[],Vector3.ZERO,false,false]
	if waiting.is_empty():return
	for id in waiting.keys():
		var row=waiting[id]
		if !is_instance_valid(row[1]) or look(id,row,dt):waiting.erase(id)
	if down.size()>1500:
		for id in down.keys():
			if !is_instance_id_valid(id):down.erase(id)

# True when this one needs no more watching.
func look(id,row,dt:float)->bool:
	var u=row[0]
	row[2]+=dt
	if row[2]>PATIENCE:
		if down.has(id) and !u.get("moving"):down[id][2]=u.p
		return true
	var now=soles(u,row[1])
	if now.is_empty():
		row[4]=now
		return false
	var walks:bool=u.get("moving")==true or u.get("marching")==true
	# Drawn where it was a frame ago: that says nothing about the feet of a walker.
	if walks and !row[4].is_empty() and trunk.distance_squared_to(row[5])<1e-8:return false
	row[5]=trunk
	var before=row[4]
	row[4]=now
	var last=down.get(id)
	if !last:
		last=[Vector3.ZERO,Vector3.ZERO,Vector2(INF,INF)]
		down[id]=last
	# The first picture of somebody who stands there already shows the prints too.
	if before.is_empty() and (walks or last[2].x<INF):return false
	var kind:int=w.HERO if u.get("hero")==true else w.BOOT
	if not u is Dictionary:kind=w.SMALL if u.size<.27 else (w.HERO if u.size>.38 else w.BOOT)
	var size:float=[1.,1.26,.65][kind-w.BOOT]
	var length:float=.074*size
	var rest=0
	for side in 2:
		var heel:Vector3=now[side*2]
		var tip:Vector3=now[side*2+1]
		var mid:Vector3=(heel+tip)*.5
		var slide:float=.0 if before.is_empty() else mid.distance_to((before[side*2]+before[side*2+1])*.5)/maxf(dt,.0001)
		if mid.distance_to(last[side])<length*(.7 if walks else .4):
			rest+=1
			# It touched down while the shoe still slid a little: now that it stands,
			# the same print moves right under it, once.
			if !row[6+side] or slide>CALM:continue
			row[6+side]=false
			if mid.distance_to(last[side])<.006:continue
		else:
			if slide>STILL:continue
			row[6+side]=slide>CALM
			rest+=1
		var p:Vector2=w.coords(mid)
		if maxf(heel.length(),tip.length())-w.R-maxf(.0,w.altitude(p))>LOW*size:
			rest-=1
			continue
		last[side]=mid
		if w.altitude(p)>.28:w.press(p,way(p,tip-heel),kind,0,side)
		if walks:
			# The next foot comes down one step further on. Ask again a little before.
			if u is Dictionary and u.has("last_step"):
				var step:float=.60 if u.get("hero",false) else STEP*minf(1.,size)
				u.last_step=u.p-Vector2(sin(u.yaw),cos(u.yaw))*maxf(.0,STEP-.72*step) if u.has("yaw") else u.p
				u.heel=-1 if side else 1
				return true
	if walks or rest<2:return false
	last[2]=u.p
	return true

# A direction in the world as an angle on the map.
func way(p:Vector2,d:Vector3)->float:
	var b:Basis=w.frame(p)
	return atan2(d.dot(b.z),d.dot(b.x))
