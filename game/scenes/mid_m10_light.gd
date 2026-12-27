extends RefCounted
# The third lamp, lit for the first time in the whole game. By a child, in a
# boat, for two people she can't see. The dark is the picture: every light in it
# can be counted, and there are two of them, and then there are three.
# Both boats have their sails up, and nobody's boat is ever empty.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const K=preload("res://broll.gd")
const M=preload("res://stage_m10.gd")
const STILLS=[1.,4.,6.5,11.,13.,17.,20.,23.,25.5,28.,30.5,32.,33.5]
static func run(c):
	var w=c.w
	B.poses(c)
	var bay=S.stage_shore(c,w.REACH)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	var p:Vector2=K.go(c,bay.berth,sea,15.)
	c.light("ash",0,{"night":.9,"sunset":.42,"vent":.55,"exposure":1.1})
	var fog=B.veil(c,p,21.,bay.p,Color(.15,.17,.235),Color(.36,.20,.16))
	# Down to the edge of the sea and past it, also for a lens that goes up.
	fog.transform=Transform3D(c.w.frame(p).scaled_local(Vector3(1.,1.6,1.)),c.w.up(p)*(c.w.R+4.1))
	B.snuff(c,p,7.,true)
	B.lift_gate(c,p,200.)
	c.music("m_still_cold",1.1,.4)
	c.fill(.55)
	c.hand(.4)
	var flakes=B.ash(c,p,620,11.)
	flakes.set_shader_parameter("high",6.)
	var skiff=c.boat(M.off(c,p,side,-6.),side,{"sail":1.,"lantern":false})
	var small=c.boat(M.off(c,p,side,1.2,sea,.7),-side,{"sail":1.,"lantern":false,"size":.72})
	var joss=c.actor("brother",0,p)
	steer(c,skiff,joss)
	var pim=c.actor("child",0,p,B.PIM.merged({"cloth":Color(.50,.06,.04)},true)) # red, as in the other scenes
	c.board(pim,small,0,"bench")
	var third=c.lamp(p,.0,.28,false)
	S.drive(c,skiff.node,func():if !third.has("who") and !third.has("shore"):third.at=skiff.node.transform*Vector3(.15,.26,.0))
	c.glow(small,1.,Color("c4d4ff"),1.1,3.4,.1)
	c.glow(skiff,.8,Color("ff9a6a"),1.1,3.2,.1)
	S.stars(c)
	# 1. Black water, and she is sitting exactly where she was told to.
	c.look(pim,joss)
	c.look(joss,pim)
	c.sail(small,M.off(c,p,side,.9,sea,.75),30.,"linear")
	c.sail(skiff,M.off(c,p,side,-.9,sea,-.25),12.,"out")
	c.focus(small,0,.04)
	M.after(c,2.2,func():c.say("r_1"))
	await c.cam(M.line(c,M.off(c,p,side,10.5,sea,16.),2.8,M.off(c,p,side,.6,sea,.7),.8,{"fov":34,"side":-.2}),M.line(c,M.off(c,p,side,3.4,sea,12.5),1.9,M.off(c,p,side,.2,sea,.4),.6,{"fov":34,"side":.0}),4.6,"soft")
	# 2. Two boats, from above, one coming to the other.
	c.focus(null,0,.02)
	M.after(c,.4,func():c.say("r_2"))
	M.after(c,4.2,func():c.say("r_3"))
	await c.cam({"p":p,"h":.2,"yaw":c.behind(sea)-.5,"pitch":48.,"d":18.5,"fov":34},{"yaw":c.behind(sea)+.35,"pitch":25.,"d":11.},7.,"linear")
	# 3. She sits with him now. The boat she waited in is out of the picture.
	M.gone(c,[small])
	c.board(pim,skiff,1,"bench")
	pim.yaw=PI
	c.look(joss,pim)
	c.look(pim,joss)
	c.glow(skiff,.9,Color("c4d4ff"),.9,3.2,.1)
	c.focus(skiff,0,.04)
	M.after(c,.4,func():c.say("r_4"))
	M.after(c,1.9,func():c.say("r_5"))
	M.after(c,3.4,func():c.say("r_6"))
	# Before the pause after "Yes.", or nothing is heard there. Thirteen seconds into
	# this piece it opens up: that is when she lights the lamp.
	M.after(c,4.6,func():c.music("m_mid_light",1.4,1.1))
	await c.cam(M.line(c,M.off(c,p,side,5.4,sea,8.4),1.2,M.off(c,p,side,-.7,sea,-.2),.7,{"fov":34,"side":.5}),M.line(c,M.off(c,p,side,-1.6,sea,10.4),2.4,M.off(c,p,side,-.8,sea,-.2),.7,{"fov":34,"side":.5}),5.7,"linear")
	# 4. Nothing in any direction. Then the lens goes up, and over the edge of the
	# sea there is something after all.
	S.clear(c,bay.p,4.)
	# He stands there from the start, a lamp in each hand, held well apart, or from out
	# here the two would be one. The far glow of each lies on the lamp itself.
	var tam=c.actor("younger",0,bay.p,{"face":sea,"pose":"hold"})
	tam.star=true
	var both=apart(c,tam)
	var dots=halo(c,both,.27)
	c.light("ash",5.,{"night":.88,"sunset":.5,"vent":.6,"exposure":1.1})
	c.focus(null,0,.0)
	c.look([pim,joss],bay.p)
	M.after(c,.5,func():c.say("r_7"))
	M.after(c,3.5,func():c.say("r_8"))
	await c.cam(M.line(c,M.off(c,p,side,2.,sea,12.),3.4,p,.8,{"fov":32}),M.line(c,M.off(c,p,side,5.,sea,10.),9.8,M.off(c,p,side,-.2,sea,-4.),.8,{"fov":36}),6.2,"inout")
	# 5. Who stands there. The sea comes up to his knees and he does not move.
	# The same burning sky as over the boat: it is the same minute of the same night.
	fog.visible=false
	var smoke=B.veil(c,bay.p,21.,M.off(c,bay.p,side,9.,sea,11.),Color(.15,.17,.235),Color(.36,.20,.16))
	smoke.transform=Transform3D(c.w.frame(bay.p).scaled_local(Vector3(1.,1.6,1.)),c.w.up(bay.p)*(c.w.R+4.1))
	dots.set_shader_parameter("gain",.0)
	B.hold(c,bay.p,9.)
	var fall=B.ash(c,bay.p,560,8.)
	fall.set_shader_parameter("high",5.)
	c.light("ash",0,{"night":.88,"sunset":.5,"vent":.6,"exposure":1.1})
	c.look(tam,p)
	M.after(c,.8,func():c.say("r_9"))
	var a=M.line(c,M.off(c,bay.p,side,-6.5,sea,-6.5),1.2,M.off(c,bay.p,side,.0,sea,1.5),.7,{"fov":34,"side":.37})
	K.foreground(c,"rock",.75,{"shot":a,"dist":2.1,"angle":.42,"tall":.85})
	S.stars(c)
	c.focus(tam,0,.05)
	await c.cam(a,M.line(c,M.off(c,bay.p,side,-3.6,sea,-9.),2.5,M.off(c,bay.p,side,.5,sea,2.5),.7,{"fov":34,"side":.37}),3.2,"linear")
	# 6. Dark. She lights it, and the lens goes up until all three are in one picture:
	# hers, and behind the edge of the sea the two that show the way home.
	smoke.visible=false
	fog.visible=true
	dots.set_shader_parameter("gain",1.)
	third.who=pim
	c.pose(pim,"offer",.1)
	c.also(pim,"bench",.1)
	c.look(joss,pim)
	c.look(pim)
	var warm=c.glow(third,.0,Color("ffb35c"),.0,4.2,.1)
	M.after(c,.3,func():c.say("r_10"))
	M.after(c,3.2,func():
		c.kindle(third,1.2)
		c.song_goal=.85
		S.ramp_value(c,1.6,func(k):warm.energy=.6*k)
		c.light("ash",3.,{"night":.86,"sunset":.5,"vent":.55,"exposure":1.04}))
	# What carries this far is the glow round the small lamp in her hands.
	M.after(c,3.5,func():S.ramp(c,halo(c,[third],.36),"gain",.0,.6,1.6))
	M.after(c,4.3,func():c.look([joss,pim],bay.p))
	M.after(c,1.9,func():c.task("v10s",false,"Steer home by the two lamps on the shore."))
	c.focus(null,0,.0)
	await c.cam(M.line(c,M.off(c,p,side,6.4,sea,6.6),1.7,M.off(c,p,side,-.6,sea,-.2),.7,{"fov":34,"side":.42}),M.line(c,M.off(c,p,side,3.2,sea,11.5),9.8,M.off(c,p,side,-.5,sea,-4.),.8,{"fov":36,"side":.2}),6.8,"soft")

# He sits aft with a hand on the loom of the steering oar. Under sail nobody rows.
static func steer(c,b,who):
	c.board(who,b,2,"bench")
	var oar=b.node.get_child(1)
	# Flatter in the water, and its handle comes in over the stern to him.
	oar.rotation.z=-.3
	var top=Vector3(.42,.351,.05)
	var mid=top*.5
	var loom=S.part(oar,S.rod(.011,.013,top.length(),8),S.paint(Color(.34,.21,.12),.85),mid)
	loom.quaternion=Quaternion(Vector3.UP,top.normalized())
	who.seat.z-=.05
	who.reach(null,func():return oar.global_transform*(top*.93),.02)

# Two lamps on two open hands, an arm's length apart.
static func apart(c,who)->Array:
	var out=[c.lamp(who.p,.0,.29),c.lamp(who.p,.0,.29)]
	for l in out:l.power=1.
	var palm=func(s:float):
		if !is_instance_valid(who.node):return null
		var n=who.node.basis.orthonormalized()
		return who.node.position+n.x*.22*s+n.y*.335+n.z*.085
	S.drive(c,c.stage,func():
		for i in 2:
			var at=palm.call(1. if i else -1.)
			if at!=null:out[i].at=at+who.node.basis.y.normalized()*.19*.29)
	who.reach(palm.bind(1.),palm.bind(-1.),.02)
	return out

# The glow that carries far, on the lamps themselves and wherever they go. A hand's
# breadth towards the lens, so that nothing cuts it.
static func halo(c,list:Array,size:float)->ShaderMaterial:
	var m=B.lights(c,list.map(func(_l):return [c.g.centre,.0,.0,size]))
	var o=c.stage.get_child(-1)
	S.drive(c,o,func():
		for i in list.size():
			var at:Vector3=list[i].get("now",list[i].at)
			var eye:Vector3=c.g.cam.position
			o.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,at+(eye-at).normalized()*.16)))
	return m
