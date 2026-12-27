extends RefCounted
# People of a scene touch the ground. Snow has a height of its own, a melted
# hearth has none, so the land alone does not say where a sole belongs. And a
# body that sits or kneels leaves a soft dark place where it meets the ground.
#   top(c,p)          height of what one stands on over the land: snow, earth
#   seat(c)           "sit" for this scene: seat and soles on the ground, knees up
#   sheet(c,who,...)  the dark places under one person, call it in every picture
const Perch=preload("res://perch.gd")
const DEEP=.033
const JOINTS=[["mixamorig_LeftToeBase",.075,.03],["mixamorig_RightToeBase",.075,.03],["mixamorig_LeftFoot",.08,.09],["mixamorig_RightFoot",.08,.09],["mixamorig_LeftLeg",.11,.16],["mixamorig_RightLeg",.11,.16],["mixamorig_Hips",.25,.34]]
static var blot:GradientTexture2D

# The same sums as in the vertex part of globe.gdshader.
static func top(c,p:Vector2)->float:
	var h:float=c.w.altitude(p)
	var du=c.w.altitude(p+Vector2(.5,.0))-c.w.altitude(p-Vector2(.5,.0))
	var dv=c.w.altitude(p+Vector2(.0,.5))-c.w.altitude(p-Vector2(.0,.5))
	var steep=Vector2(du,dv).length()
	var deep=DEEP*smoothstep(.04,.55,h)*(1.-smoothstep(.2,.82,steep))
	var lay=c.g.climate.get("lay")
	if !lay or lay.base.is_empty():return deep*c.g.climate.state.z
	var at=p*4.+Vector2(512.,256.)
	var o=at.floor()
	var part=at-o
	var way=.0
	var heap=.0
	for j in 4:
		var x=clampi(int(o.x)+j%2,0,lay.WIDTH-1)
		var y=clampi(int(o.y)+j/2,0,lay.HEIGHT-1)
		var k=(part.x if j%2 else 1.-part.x)*(part.y if j/2 else 1.-part.y)
		var i:int=(y*lay.WIDTH+x)*4
		way+=k*lay.base[i]/255.
		heap+=k*lay.base[i+2]/255.
	var warm=.0
	for f in c.fires:
		var d=Vector2((p.x-f.p.x)*cos(p.y/c.w.R),p.y-f.p.y).length()
		warm=maxf(warm,1.-d/lay.HEAT)
	deep*=(1.-.62*way)*(1.-smoothstep(.12,.42,warm))
	deep+=(1.-smoothstep(.5,1.,steep))*(maxf(.0,heap-.502)*.150+minf(.0,heap-.502)*.036)*(1.-way)*(1.-smoothstep(.05,.3,warm))
	return maxf(.0,deep)*c.g.climate.state.z

# Somebody who sits on the ground: thighs up, shins down as far as this body needs
# to have its soles exactly where its seat is.
static func seat(c):
	for a in c.actors:
		var m=null
		for o in a.meshes:
			if o is MeshInstance3D and o.skin!=null:
				m=o
				break
		if m==null:continue
		var flesh=Perch.body(a.rig,m)
		if flesh.is_empty():continue
		var unit:float=a.into.basis.y.length()
		var hips:int=a.rig.find_bone("mixamorig_Hips")
		var joint:int=a.rig.find_bone("mixamorig_LeftUpLeg")
		# Flesh gives way under the weight.
		var soft:float=flesh.seat*.86
		a.rests[hips]=((a.into*a.rig.get_bone_global_rest(hips).origin).y-(a.into*a.rig.get_bone_global_rest(joint).origin).y)+soft*unit
		if c.poses.has("sit"):continue
		var pose={"spine":.26,"head":-.04,"la":Vector3(.16,-.62,.76),"lf":Vector3(-.22,-.02,1.),"ra":Vector3(.16,-.66,.72),"rf":Vector3(-.22,-.08,1.)}
		for row in [["l",.62],["r",.78]]:
			var rise=sin(row[1])
			var fall=clampf((soft+flesh.thigh*rise-flesh.sole)/flesh.shin,.1,.97)
			var out=.20
			pose[row[0]+"u"]=Vector3(out,rise,sqrt(1.-rise*rise-out*out))
			pose[row[0]+"l"]=Vector3(-.04,-fall,sqrt(maxf(.01,1.-fall*fall)))
			pose[row[0]+"t"]=Vector3(.14*flesh.toe.x,flesh.toe.y,flesh.toe.x)
		c.poses["sit"]=pose
		# Only arms and back: laid over "sit", so that no two sit alike.
		c.poses["sit_clasp"]={"la":Vector3(.10,-.56,.80),"lf":Vector3(-.62,-.30,.72),"ra":Vector3(.10,-.60,.78),"rf":Vector3(-.62,-.38,.70),"spine":.10,"head":.06}
		c.poses["sit_prop"]={"ra":Vector3(.42,-.90,-.22),"rf":Vector3(.10,-1.,-.06),"la":Vector3(.12,-.58,.78),"lf":Vector3(-.30,-.45,.84),"spine":-.20,"head":.06,"turn":.12}

static func dark()->GradientTexture2D:
	if blot==null:
		var g=Gradient.new()
		g.offsets=PackedFloat32Array([.0,.25,.55,.8,1.])
		g.colors=PackedColorArray([Color(0,0,0,.92),Color(0,0,0,.74),Color(0,0,0,.30),Color(0,0,0,.07),Color(0,0,0,0)])
		blot=GradientTexture2D.new()
		blot.gradient=g
		blot.fill=GradientTexture2D.FILL_RADIAL
		blot.fill_from=Vector2(.5,.5)
		blot.fill_to=Vector2(1.,.5)
		blot.width=128
		blot.height=128
	return blot

static func spot(c)->Decal:
	var o=Decal.new()
	o.texture_albedo=dark()
	o.upper_fade=.4
	o.lower_fade=.4
	c.stage.add_child(o)
	return o

# much = how strongly these show: a ground that paints its own needs none.
static func under(c,store:Dictionary,a,floor_h:float,much:float):
	if DisplayServer.get_name()=="headless":return
	var row=store.get(a)
	if row==null:
		if much<=.01:return
		row=JOINTS.map(func(_x):return spot(c))
		row.append(spot(c))
		store[a]=row
	var to:Transform3D=a.rig.global_transform
	var ground0:float=c.w.R+maxf(.0,c.w.altitude(a.p))+floor_h
	var frame:Basis=c.w.frame(a.p)
	var sits=.0
	for i in JOINTS.size():
		var o:Decal=row[i]
		var j=a.rig.find_bone(JOINTS[i][0])
		var q:Vector3=to*a.rig.get_bone_global_pose(j).origin
		var high=(q.length()-ground0)/a.size-JOINTS[i][2]
		var k=(1.-smoothstep(.02,.40,high))*much
		if i==6:sits=k
		o.visible=k>.02
		if !o.visible:continue
		var r:float=JOINTS[i][1]*a.size*3.4
		o.size=Vector3(r*2.,.10,r*2.)
		o.transform=Transform3D(frame,q.normalized()*ground0)
		o.albedo_mix=.70*k
	# And a long soft one away from the fire they look at.
	var long:Decal=row[-1]
	var best=.0
	var from=Vector2.ZERO
	for f in c.fires:
		var k=f.power/(1.+f.p.distance_squared_to(a.p)*.35)
		if k>best:
			best=k
			from=f.p
	long.visible=best>.06 and much>.02
	if !long.visible:return
	var way:Vector3=(c.w.up(a.p)-c.w.up(from)).slide(frame.y).normalized()
	var tall=lerpf(1.15,.62,sits)*a.size
	long.size=Vector3(a.size*.95,.10,tall*2.)
	long.transform=Transform3D(Basis(frame.y.cross(way),frame.y,way),c.w.up(a.p)*ground0+way*tall*.72)
	long.albedo_mix=.62*much*smoothstep(.06,.30,best)
