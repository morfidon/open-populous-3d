extends RefCounted
# "There was a third light". A fire the size of a hat above a sea of cloud, and the
# other sea she has carried about for seven winters: the one that burned.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const W=preload("res://broll.gd")
const X=preload("res://broll_se.gd")
const STILLS=[.8,3.2,5.4,7.,9.5,12.,14.5,16.5,19.,21.5,24.,27.]
static func run(c):
	var w=c.w
	B.poses(c)
	var p:Vector2=B.hilltop(c,w.CROWN,5.)
	B.hold(c,p,9.)
	var above={"exposure":1.14}
	c.light("night",0,above)
	c.music("m_still_cold",.65,1.)
	B.air0(c,"amb_summit2",.18)
	c.fill(.6)
	c.hand(.2)
	var out=B.outlook(c,p)
	var side=Vector2(-out.y,out.x)
	var high=w.altitude(p)-.85
	# The cloud lies lower than the lens counts, and flat where the hill stands in
	# it, or pieces of it lie on the grass.
	var bed=high-.2
	var sea=S.cloud_sea(c,p,bed,Vector3(-.35,.62,-.6),0.,[[w.spot(p-out*3.2-side*2.3),4.4]],{"shine":Vector3(.34,.45,.74),"body":Vector3(.05,.105,.30),"breath":.22})
	S.Cloud.lamp(sea,Transform3D(w.frame(p),w.up(p)*(w.R+bed)),w.spot(p,.6),Color("ff9a48"),2.6,.9)
	B.embers(c,p,.40)
	# The far ones too: the orb of the south gate and a tower fire stood over the clouds as loose sparks.
	B.lift_gate(c,p,999.)
	B.snuff(c,p,14.)
	B.snuff(c,p,14.,true)
	c.glow(p,.7,Color("ff9a48"),.4,3.2,.1)
	# No wind: it stands on the grass and hangs its head.
	var air=X.balloon(c,func(_t):return w.spot(p-side*3.-out*.4))
	air.heading=.7
	var joss=c.actor("brother",0,p-side*.82-out*.12,{"face":side,"pose":"sit"})
	var nav=c.actor("navigator",0,p+side*.82-out*.1,{"face":-side,"pose":"kneel_low"})
	S.stars(c)
	c.look([nav,joss],p)
	var at=func(d:float,x:float,up:float)->Vector3:return X.flat(c,p,(out*d+side*x).normalized(),Vector2(d,x).length(),high+up)
	# 1. In over the moonlit cloud toward a spark on a rock.
	c.focus(p,0,.0)
	c.cam(W.lens(c,at.call(22.,7.,1.3),at.call(.0,.0,1.2),{"fov":32,"side":.14}),W.lens(c,at.call(14.5,1.6,2.9),at.call(.0,-.4,1.0),{"fov":32,"side":.20}),6.,"out")
	await c.wait(.9)
	await c.say("t6_1","","",.7)
	await c.say("t6_2","","",.3)
	c.say("t6_3")
	await c.wait(.8)
	# 2. That night: the sea on fire, one boat that gets away, and behind it...
	X.sheet_of(c,"CloudSea",false)
	X.off([joss,nav])
	c.light("night",0,{"night":1.,"sunset":.2,"vent":.7,"dry":.3,"exposure":.88})
	B.air0(c,"amb_shore_night1",.22)
	var roar=burning_sea(c)
	var dir=W.sun_side(c)
	var o={"near":c.g.BASE,"dir":dir,"seed":0}
	var b0:Vector2=W.water(c,o,14.,2.6)
	var go=func(d:float,x:float)->Vector2:return W.go(c,W.go(c,b0,dir,d),W.left(dir),x)
	var burning=X.wrecks(c,[[go.call(8.4,-3.1),.5,.95],[go.call(10.6,3.3),2.2,1.05],[go.call(12.6,-1.7),1.2,.8]])
	afloat(c,burning)
	var b=c.boat(go.call(5.8,2.0),-dir,{"sail":.7,"lantern":false})
	var her=c.actor("navigator",0,b.p)
	var him=c.actor("brother",0,b.p)
	c.board(her,b,0,"row")
	c.board(him,b,2)
	c.sail(b,go.call(.4,3.3),10.,"linear")
	# The third light. It does not come nearer.
	var third=c.lamp(go.call(11.6,.9),.0,.40)
	third.float=true
	third.power=1.
	third.first=true
	var e1=W.eye_at(c,go.call(-1.2,-.6),1.15)
	var e2=W.eye_at(c,go.call(1.2,-.6),2.5)
	c.focus(null,0,.0)
	c.cam(W.lens(c,e1,w.up(go.call(6.4,.2))*(w.R+.75),{"fov":36}),W.lens(c,e2,w.up(go.call(9.4,.4))*(w.R+.5),{"fov":36}),4.9,"inout")
	await c.wait(.3)
	c.say("t6_4")
	await c.wait(4.6)
	# Low over the water, the burning ones on both sides: only that light, and the lens goes toward it.
	X.off([her,him])
	b.node.visible=false
	# High enough that the curve of the sea never hides it.
	c.cam(W.lens(c,W.eye_at(c,go.call(1.6,3.9),2.3),w.up(go.call(11.6,.9))*(w.R+.45),{"fov":34}),W.lens(c,W.eye_at(c,go.call(4.3,.7),1.8),w.up(go.call(11.6,.9))*(w.R+.6),{"fov":30}),4.4,"inout")
	await c.wait(4.2)
	if is_instance_valid(roar):roar.queue_free()
	# 3. Seven winters. High over the two of them, once round, from beyond the edge.
	X.away(c,burning)
	turf(c)
	c.lamps.erase(third)
	X.sheet_of(c,"CloudSea",true)
	X.off([joss,nav],false)
	c.light("night",0,above)
	c.look(joss,p)
	c.look(nav,joss)
	var y=c.behind(out)
	c.focus(p,0,.02)
	c.cam({"p":p,"h":.35,"yaw":y+3.4,"pitch":17.,"d":8.2,"fov":34},{"yaw":y+2.6,"pitch":27.,"d":9.4},6.2,"linear")
	await c.wait(.7)
	await c.say("t6_5","","",.45)
	await c.say("t6_6","","",.35)
	c.pose(joss,"kneel",.5)
	await c.say("t6_7","","",.1)
	c.pose(joss,"stand",.7)
	await c.wait(.7)
	# 4. He goes as far away from her as the rock allows. The lens goes farther.
	joss.set_pose("stand",.0)
	joss.snap_pose()
	joss.p=p-side*1.3+out*.5
	c.look(joss)
	c.follow(joss,[p-side*1.5+out*1.3,p-side*1.3+out*2.5])
	c.look(nav,joss)
	c.music("m_mid_third",.6,2.)
	c.cam(W.lens(c,at.call(-6.2,3.4,2.5),at.call(.8,-.6,1.),{"fov":34}),W.lens(c,at.call(-14.,7.5,6.9),at.call(2.,-.6,.4),{"fov":38}),8.,"inout")
	c.focus(null,0,.0)
	await c.wait(.8)
	c.say("t6_8")
	await c.wait(4.)
	c.pose(nav,"bow",2.)
	c.also(nav,"kneel_low",.5)
	await c.wait(3.2)

# Low far fire under the burning ships, from the cut to them to the cut away. It
# fades in, and it is gone with its picture.
static func burning_sea(c):
	var before=c.streams.size()
	c.sound("amb_fire_small1",null,1.2)
	if c.streams.size()==before:return null
	var fire=c.streams.back()
	var full:float=fire.get_meta("full")
	var t0:float=c.t
	fire.set_meta("full",.0)
	fire.volume_linear=.0
	S.drive(c,fire,func():fire.set_meta("full",full*smoothstep(.0,.6,c.t-t0)*(1.-smoothstep(8.6,9.1,c.t-t0))))
	return fire

# The wrecks lie in the water like every boat: keel under it, and they rise and
# fall with the sea. Their fires stand in them and go along.
static func afloat(c,rows:Array):
	var ship:Node3D=null
	var rest:Transform3D
	for o in rows:
		if o is Node3D:
			ship=o
			rest=o.transform
			ride(c,o)
		else:follow(c,o.view.node.get_parent(),ship,rest)

static func ride(c,o:Node3D):
	var at:Vector2=c.w.coords(o.position)
	var size=o.basis.get_scale()
	var b=o.basis.orthonormalized()
	S.drive(c,o,func():
		var wave:Transform3D=c.g.water.hull(at,b,size.x,c.g.elapsed+c.t)
		o.transform=Transform3D(wave.basis.scaled_local(size),wave.origin-wave.basis.y.normalized()*.04))

static func follow(c,holder:Node3D,ship:Node3D,rest:Transform3D):
	var seat=rest.affine_inverse()*holder.transform
	S.drive(c,holder,func():holder.transform=ship.transform*seat)

# The meadow thins out as the lens goes away, and in one long pull back that is
# grass which disappears. From here on it stays as thick as it was close by. The
# meadow writes its own number every frame, so this comes after it, and the hook
# holds neither the scene nor the board.
static func turf(c):
	var land=weakref(c.w)
	var call0=func():
		var w=land.get_ref()
		if !w or !w.meadow or !w.meadow.tips:return
		w.meadow.mat.set_shader_parameter("proximity",1.)
		if w.meadow.rings:
			for ring in w.meadow.rings.rings:ring[1].set_shader_parameter("near_blades",1.)
	RenderingServer.frame_pre_draw.connect(call0)
	c.stage.tree_exiting.connect(func():
		if RenderingServer.frame_pre_draw.is_connected(call0):RenderingServer.frame_pre_draw.disconnect(call0),CONNECT_ONE_SHOT)
