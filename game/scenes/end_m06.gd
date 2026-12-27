extends RefCounted
# "This time you stand here". Two lanterns go out over a dark valley, a hundred
# windows wake up, two lights answer together. Then nothing. Then the late one.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const W=preload("res://broll.gd")
const X=preload("res://broll_se.gd")
const STILLS=[1.,5.,8.,11.,14.5,18.,21.5,24.5,27.5,30.,33.,36.,40.,44.]
static func run(c):
	var w=c.w
	var g=c.g
	B.poses(c)
	var west:Vector2=g.gates[0].p
	var high=B.balcony(c,west+Vector2(-6,7),11.)
	var p:Vector2=high.p
	var out:Vector2=high.dir
	var side=Vector2(-out.y,out.x)
	S.Ground.level(c,[[p+side*.7-out*2.8,p+side*.7-out*.6,2.]],w.altitude(p)-.24,3.)
	S.Ground.turf(c,p,4.)
	B.hold(c,p,9.)
	B.lift_gate(c,p,18.)
	# The player's own people stand behind the far hill and would shine through it.
	c.clear(p+out*17.-side*15.,15.,false)
	c.clear(p+out*11.,12.,false)
	# One night for the whole scene, as dark as the tree under the moon.
	c.light("night",0,{"night":.98,"sunset":.06,"exposure":1.12})
	# No fire of the board anywhere: a red one behind the tree looked like the late light.
	B.snuff(c,p,24.)
	B.snuff(c,p,24.,true)
	# And the glowing stone over the far islet's temple: beside the tree it was a loose red light.
	var relic=c.g.climate.relic
	if is_instance_valid(relic):
		c.hidden_units.append([relic,relic.visible])
		var hush=B.Dark.new()
		hush.rows=[[relic,relic.position]]
		c.stage.add_child(hush)
	c.music("m_still_hope",.5,1.)
	B.air0(c,"amb_summit1",.13)
	c.fill(.35)
	c.hand(.2)
	var joss=c.actor("brother",0,p-side*.24,{"face":out})
	var nav=c.actor("navigator",0,p+side*.42-out*.06,{"face":out})
	S.stars(c)
	c.look([joss,nav],p+out*14.)
	var top=w.altitude(p)
	var huts=[]
	var homes=houses(c,p,out,top,huts)
	var mid:Vector2=p+out*11.
	if !homes.is_empty():
		mid=Vector2.ZERO
		for q in homes:mid+=q/homes.size()
	# When a window wakes up, second of the scene. One, a street, a hundred.
	var wake=[]
	for i in homes.size():wake.append(6.6 if i==mini(5,homes.size()-1) else (8.+.3*i if i<9 else 10.3+3.5*pow(c.rng.randf(),.8)))
	# Where two of them will rise there is no crown, neither before nor behind the light.
	var far=homes[mini(homes.size()-1,homes.size()*2/3)] if !homes.is_empty() else p+out*14.
	far=open_grass(c,far,out,homes)
	var slow=over_roofs(c,mid,homes)
	for d in [-4.,-2.,.0,2.,4.,6.,8.,10.]:c.clear(far+out*d+side*(.8+.12*d),2.3)
	print("SCENE end_m06 homes ",homes.size())
	indoors(c,huts,wake)
	# 1. Up from the grass behind a hilltop. Their two lights are already leaving.
	var way=func(k:int)->Callable:
		var x=[-.55,.35][k]
		return X.way(c,[[p+out*1.2+side*x,top+1.0+.25*k],[p+out*3.4+side*(x+.15),top+1.9+.3*k],[p+out*6.4+side*(x*1.3+.4),top+3.7+.35*k],[p+out*10.+side*(x*1.5+.6),top+5.6+.4*k]],11.)
	var pair=[]
	var t0:float=c.t
	for k in 2:
		var row=c.lamp(p,1.,.5)
		row.power=1.
		row.first=true
		var f:Callable=way.call(k)
		S.drive(c,S.node(c,Transform3D.IDENTITY),func():row.at=f.call(c.t-t0))
		row.at=f.call(.0)
		pair.append(row)
	for q in [p+out*3.,p+out*5.5,p+out*8.,p+out*10.5]:c.clear(q,2.)
	var a1=W.lens(c,w.spot(p-out*7.6-side*1.9,.75),w.spot(p+out*.5,.95),{"fov":36})
	W.foreground(c,"shrub",-1.,{"shot":a1,"dist":1.8,"angle":.40,"tall":.8})
	c.focus(p,0,.03)
	c.cam(a1,W.lens(c,w.spot(p-out*7.+side*1.5,3.1),w.spot(p+out*3.,.6),{"fov":36}),5.2,"inout")
	await c.wait(.5)
	await c.say("e6_1","","",.0)
	await c.until(func():return c.t>=t0+5.2,3.)
	# 2. Out over the dark roofs, beside the two lights.
	c.focus(pair[0],0,.03)
	var y=c.behind(out)
	c.cam({"p":pair[0],"h":-.1,"yaw":y+.80,"pitch":5.,"d":6.2,"fov":38,"side":-.12,"rise":.22},{"yaw":y+.10,"pitch":12.,"d":9.4,"side":.0,"rise":.27},4.3,"linear")
	await c.wait(.4)
	c.say("e6_2")
	await c.wait(3.9)
	# 3. The valley answers with its windows.
	c.music("m_end_m06",.5,2.)
	c.focus(null,0,.02)
	c.cam({"p":mid,"h":.4,"yaw":y-.62,"pitch":19.,"d":10.5,"fov":36},{"yaw":y+.18,"pitch":33.,"d":15.5},4.8,"linear")
	await c.wait(.4)
	c.say("wonv6")
	# "Two blinked together" is said four seconds into that line.
	await c.wait(3.9)
	# 4. Two together, up from between the roofs.
	c.clear(far,2.4)
	var two=[]
	for k in 2:
		var row=c.lamp(far+side*(.3+.95*k)-out*.8,.0,.55)
		row.seed=[.35,.5][k]
		row.power=1.
		row.first=true
		row.free=true
		row.born=c.t-.6
		row.speed=1.25
		two.append(row)
		B.cue(c,"lamp_light%d"%(k+1),far,.35)
	c.focus(two[0],0,.03)
	var see=pair_shots(c,far,out)
	c.cam(see[0],see[1],3.6,"linear")
	await c.wait(3.6)
	# 5. I held my breath. A tree, the moon on the water, and nothing at all.
	for row in two:row.goal=.0
	var tree:Vector2=W.headland(c,{"near":p,"dir":W.sun_side(c),"seed":0})
	W.lone_tree(c,{"near":p,"place":{"p":tree},"light":"","birds":0,"secs":3.6,"flip":true,"back":4.6})
	c.focus(w.spot(tree,1.2),.0,.006)
	await c.wait(3.4)
	# 6. He was always slow with the knot.
	for row in pair:c.lamps.erase(row)
	knot(c)
	await W.follow_light(c,{"near":mid,"at":slow.p,"yaw":slow.yaw,"wind":slow.wind,"light":"","more":0}.merged(SLOW))
	# 7. And from their hill: two together, and a late one over a hundred windows.
	# As long as the words that say where we go now. The lights climb to the right of them.
	var last=clampf(long(c,"next_6")+2.6,5.2,10.6)
	c.look([joss,nav],p+out*14.)
	var a7=W.lens(c,w.spot(p-out*5.6-side*1.2,3.9),w.spot(p+out*3.4,.3),{"fov":38,"side":.22})
	var b7=W.lens(c,w.spot(p-out*7.6+side*1.0,6.6),w.spot(p+out*4.4,.3),{"fov":40,"side":.22})
	joss.p=p+side*.06
	for row in two:c.lamps.erase(row)
	for k in 2:climb(c,a7,b7,Vector2([.70,.74][k],[.25,.235][k]),Vector2([.665,.705][k],[.11,.095][k]),.40,last)
	var late=climb(c,a7,b7,Vector2(.81,.365),Vector2(.75,.13),.43,last)
	c.look(joss,nav)
	c.focus(null,0,.0)
	c.card("He's still there. He still takes his time.",["One late lantern, over a hundred windows"])
	c.cam(a7,b7,last,"out")
	await c.wait(.4)
	c.next("next_6")
	await c.wait(1.8)
	c.look(nav,late)
	await c.wait(.5)
	c.look(joss,late)
	await c.wait(last-2.7)

# His sister smiles about it when the late one is on its way up, not before.
static func knot(c):
	await c.wait(.9)
	if !c.dead:c.say("e6_3")

# A lantern that climbs from one place in the picture to another while the lens
# itself is lifted: from x,y of the first frame to x,y of the last, and on.
static func climb(c,a:Dictionary,b:Dictionary,from:Vector2,to:Vector2,size:float,secs:float):
	var at0=high_up(c,a,from)
	var at1=high_up(c,b,to)
	var row=c.lamp(c.w.coords(at0),1.,size)
	row.at=at0
	row.power=1.
	var t0:float=c.t
	S.drive(c,S.node(c,Transform3D.IDENTITY),func():
		var k=(c.t-t0)/secs
		row.at=at0.lerp(at1,c.eased("out",k)+maxf(.0,k-1.)*.38)+at0.normalized()*.04*sin(k*9.+size*40.))
	# The lens tips up by a tenth of the picture on the way: hence the high end points.
	# No crown behind it or before it, all the way up.
	for k in [.0,.2,.4,.6,.8,1.]:
		var eye:Vector3=S.ray(c,a,.5,.5).eye.lerp(S.ray(c,b,.5,.5).eye,k)
		for t in c.w.props:
			if !t.small and near_line(c,eye,at0.lerp(at1,k),t.p,[.6,1.3,2.,2.6],60.)<1.:c.clear(t.p,.1)
	return row

# Ten metres into the picture, at x,y of the whole frame.
static func high_up(c,shot:Dictionary,at:Vector2)->Vector3:
	var one=c.resolve(shot)
	var line=S.ray(c,shot,.5,.5)
	var tall=tan(deg_to_rad(one.fov)*.5)
	var b=Basis.looking_at(line.dir,c.w.up(one.p))*Basis(Vector3.UP,atan(one.side*16./9.*tall))
	return line.eye+(b*Vector3((at.x*2.-1.)*tall*16./9.,(1.-at.y*2.)*tall,-1.)).normalized()*10.

# How near the line from the eye through a light passes something that stands at q.
static func near_line(c,eye:Vector3,at:Vector3,q:Vector2,heights:Array,far:float)->float:
	var dir=(at-eye).normalized()
	var best=INF
	for h in heights:
		var v:Vector3=c.w.spot(q,h)-eye
		var l=v.dot(dir)
		if l>.4 and l<far:best=minf(best,(v-dir*l).length())
	return best

# 10: a hut or the ground stands before the light.
static func hidden(c,eye:Vector3,at:Vector3,homes:Array)->float:
	var d=eye.distance_to(at)
	for q in homes:
		if near_line(c,eye,at,q,[.2,.5,.8],d+.3)<.62:return 10.
	for i in range(1,20):
		var x=eye.lerp(at,i*.05)
		var land:float=c.w.altitude(c.w.coords(x))
		if land>.0 and x.length()-c.w.R<land:return 10.
	return .0

static func pair_shots(c,far:Vector2,out:Vector2)->Array:
	var w=c.w
	var side=Vector2(-out.y,out.x)
	return [W.lens(c,w.spot(far-out*6.6+side*3.2,1.5),w.spot(far+side*.8,.7),{"fov":36}),W.lens(c,w.spot(far-out*7.6+side*1.6,3.0),w.spot(far+side*.9,2.2),{"fov":36})]

# The nearest grass from which both lights can be seen from their first moment on.
static func open_grass(c,far:Vector2,out:Vector2,homes:Array)->Vector2:
	var side=Vector2(-out.y,out.x)
	var best=INF
	var found=far
	for i in range(-10,11):
		for j in range(-8,9):
			var f=far+side*i*.5+out*j*.5
			var cost=f.distance_to(far)
			if cost>=best:continue
			var see=pair_shots(c,f,out)
			for k in 2:
				var q=f+side*(.3+.95*k)-out*.8
				if c.w.altitude(q)<.12 or W.built(c,q,.8) or homes.any(func(o):return o.distance_to(q)<.95):cost+=100.
				cost+=W.steepness(c,q,.6)*4.
				if cost>=best:break
				for shot in see:
					var eye:Vector3=S.ray(c,shot,.5,.5).eye
					for h in ([.15,.6] if shot==see[0] else [1.2]):
						if hidden(c,eye,c.w.spot(q,h),homes)>=10.:cost+=20.
			if cost<best:
				best=cost
				found=f
	for shot in pair_shots(c,found,out):
		var eye:Vector3=S.ray(c,shot,.5,.5).eye
		for k in 2:
			for h in [.4,1.2,2.2]:
				var at:Vector3=c.w.spot(found+side*(.3+.95*k)-out*.8,h)
				for t in c.w.props:
					if !t.small and near_line(c,eye,at,t.p,[.6,1.3,2.,2.6],40.)<1.:c.clear(t.p,.1)
	print("SCENE end_m06 pair ",found," cost ",best)
	return found

# Where the slow one leaves from: the shore behind the village, seen back over all
# its roofs. North of here stands a tower with a red fire: never that way.
const SLOW={"secs":5.2,"rise":4.4,"d":12.,"pitch":25.,"size":.62}
static func over_roofs(c,mid:Vector2,homes:Array)->Dictionary:
	var best={"p":mid,"yaw":PI+2.1,"wind":Vector2.from_angle(PI*.5-2.1),"cost":INF}
	for p in W.around(c,mid+Vector2(-10.1,-2.1),3.6,.8):
		if c.w.altitude(p)<.12 or W.built(c,p,.8) or W.steepness(c,p,.5)>.3 or homes.any(func(o):return o.distance_to(p)<.95):continue
		for ahead in [2.0,2.12,2.24]:
			var row={"p":p,"yaw":ahead+PI,"wind":Vector2.from_angle(PI*.5-ahead),"roofs":[],"cost":.0}
			for k in [.0,.35,.65,1.]:
				var at:Array=slow_at(c,row,k)
				var hid=hidden(c,at[0],at[1],homes)
				row.cost+=hid if hid>=10. else .0
				if k>.5 and !sky(c,at[0],at[1]):row.cost+=3.
				var b=Basis.looking_at(at[1]-at[0],c.w.up(p))
				var low=-.215-.306*lerpf(-.12,.18,k)
				var n=0
				for o in homes:
					var v:Vector3=(c.w.spot(o,.3)-at[0])*b
					if v.z<-3. and absf(v.x/v.z)<.48 and v.y/-v.z>low and v.y/-v.z<low+.4:n+=1
				row.roofs.append(n)
				row.cost-=minf(n,14.)*.15
				if row.cost>best.cost+4.:break
			if row.roofs.size()==4 and row.cost<best.cost:best=row
	# And no crown behind it on the way.
	for k in [.0,.2,.4,.6,.8,1.]:
		var at:Array=slow_at(c,best,k)
		for t in c.w.props:
			if !t.small and near_line(c,at[0],at[1],t.p,[.6,1.3,2.,2.6],40.)<.9:c.clear(t.p,.1)
	print("SCENE end_m06 slow one ",best)
	return best

static func sky(c,eye:Vector3,at:Vector3)->bool:
	var dir=(at-eye).normalized()
	for i in range(1,60):
		var x=at+dir*i*.6
		if x.length()-c.w.R<maxf(.0,c.w.altitude(c.w.coords(x))):return false
	return true

# The lens and the light of follow_light in broll.gd, k of the way up.
static func slow_at(c,row:Dictionary,k:float)->Array:
	var up=SLOW.rise*k*k*(1.6-.6*k)
	var q=W.go(c,row.p,row.wind,up*.36)
	var at:Vector3=c.w.up(q)*(c.w.R+c.w.altitude(row.p)+.3+up)
	var f:Basis=c.w.frame(q)
	var y=row.yaw+lerpf(-.5,.45,k)
	var lean=deg_to_rad(lerpf(15.,SLOW.pitch,k))
	return [at+((f.x*sin(y)+f.z*cos(y))*cos(lean)+f.y*sin(lean))*maxf(7.5,lerpf(5.6,SLOW.d,k)),at]

# Every door looks up at the hill, one a little more to the left, one to the right.
static func homes_turn(p:Vector2,q:Vector2)->float:return atan2(p.x-q.x,p.y-q.y)+.45*sin(q.x*7.+q.y*3.)

# Real roofs on level ground that a lens behind the two of them can see.
static func houses(c,p:Vector2,out:Vector2,top:float,huts:Array)->Array:
	var w=c.w
	var homes=[]
	var tries=0
	while homes.size()<34 and tries<6000:
		tries+=1
		var q=p+out.rotated(c.rng.randf_range(-.7,.7))*lerpf(5.,20.,sqrt(c.rng.randf()))
		var h=w.altitude(q)
		if h<.12 or h>top-.18 or !S.sees(c,p-out*4.6,3.,q,.3):continue
		var flat=.0
		for k in 4:flat=maxf(flat,absf(w.altitude(q+Vector2.from_angle(k*PI*.5)*.6)-h))
		if flat>.12 or homes.any(func(o):return o.distance_to(q)<1.25):continue
		if w.occupied.any(func(o):return o[0].distance_to(q)<o[1]+.7):continue
		homes.append(q)
	homes.sort_custom(func(a,b):return a.distance_to(p)<b.distance_to(p))
	for i in homes.size():
		c.clear(homes[i],.75)
		# Every fourth door looks the other way, down to the shore.
		huts.append(c.prop("house",homes[i],.5,homes_turn(p,homes[i])+(2.5 if i%4==2 else .0)))
	return homes

# Somebody is at home. The door of house.glb is a real opening: behind it, inside the
# arch, the room is warm. The two windows are painted on the wall: a flat pane lies on
# each glass, as big as the glass and turned like the wall there. No light stands before
# a house. Rows: middle, way out of the wall, size, all in the frame of the model.
const OPENINGS=[
	[Vector3(.0,-.50,.47),Vector3(.0,.0,1.),Vector2(.46,.52)],
	[Vector3(.404,-.411,.485),Vector3(.567,-.098,.818),Vector2(.090,.172)],
	[Vector3(-.412,-.399,.481),Vector3(-.590,-.090,.802),Vector2(.090,.172)]]
const ROOM="""shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled;
uniform float age=0.;
varying float on;
varying float glass;
void vertex(){
	glass=INSTANCE_CUSTOM.g;
	on=smoothstep(0.,1.1,age-INSTANCE_CUSTOM.r)*(.93+.07*sin(TIME*(2.+3.*INSTANCE_CUSTOM.b)+INSTANCE_CUSTOM.b*40.));
}
void fragment(){
	vec2 q=vec2(UV.x*2.-1.,1.-UV.y);
	if(glass>.5){
		// A round top, and the bars of the painted window.
		float high=max(q.y-.62,0.)/.38;
		if(on<.03 || q.x*q.x+high*high>1.)discard;
		float w=.10;
		float bar=max(1.-smoothstep(w*.5,w,abs(q.x+.08)),max(1.-smoothstep(w*.25,w*.5,abs(q.y-.29)),1.-smoothstep(w*.25,w*.5,abs(q.y-.57))));
		ALBEDO=mix(vec3(1.7,.80,.21),vec3(.30,.11,.03),bar*.8)*on;
	}else{
		// Brightest over the hearth, darker up under the roof and at the posts.
		float far=length((q-vec2(.12,.30))*vec2(.95,1.35));
		vec3 warm=mix(vec3(1.65,.76,.19),vec3(.42,.125,.022),smoothstep(.08,.98,far));
		ALBEDO=mix(vec3(.012,.009,.011),warm,on);
	}
}
"""
static func indoors(c,huts:Array,wake:Array):
	if huts.is_empty():return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=huts.size()*OPENINGS.size()
	for i in huts.size():
		var body:Node3D=huts[i].find_children("*","MeshInstance3D",true,false)[0]
		for k in OPENINGS.size():
			var o=OPENINGS[k]
			var b=Basis.looking_at(-o[1].normalized(),Vector3.UP).scaled_local(Vector3(o[2].x,o[2].y,1.))
			mm.set_instance_transform(i*OPENINGS.size()+k,huts[i].transform*body.transform*Transform3D(b,o[0]+(o[1].normalized()*.014 if k else Vector3.ZERO)))
			mm.set_instance_custom_data(i*OPENINGS.size()+k,Color(wake[i]+.7*k,1. if k else .0,fposmod(i*.618,1.),.0))
	var o=MultiMeshInstance3D.new()
	o.multimesh=mm
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb=AABB(-Vector3.ONE*(c.w.R+30.),Vector3.ONE*(c.w.R+30.)*2.)
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=ROOM
	o.material_override=m
	c.stage.add_child(o)
	var t0:float=c.t
	S.drive(c,o,func():m.set_shader_parameter("age",c.t-t0))

# How long a line takes, also while its recording is still missing.
static func long(c,id:String)->float:
	var clip=c.clip_of(id,true)
	return clip.get_length() if clip else maxf(1.7,str(c.lines.get(id,{}).get("text","")).length()/15.5+1.)
