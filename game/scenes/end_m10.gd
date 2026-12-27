extends RefCounted
# "It's tied". The place of the first ending again: a headland, a fire, two lights
# that are already up. The sea has waited as long as he has.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const K=preload("res://broll.gd")
const M=preload("res://stage_m10.gd")
const STILLS=[1.,4.,6.5,9.,11.5,14.5,17.,20.,22.5,25.,27.,31.,34.,37.,39.5]
# So long both of them hold the last one.
const HOLD=1.1
static func run(c):
	var g=c.g
	B.poses(c)
	var bay=S.stage_shore(c,g.BASE)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	B.hold(c,bay.p,13.)
	B.hold(c,bay.p-sea*7.,9.)
	c.light("night",0,{"night":.86,"sunset":.45,"exposure":1.08})
	c.music("m_still_hope",1.15,.4)
	c.place("amb_shore_night",.1)
	c.fill(.45)
	c.hand(.15)
	var p:Vector2=bay.crest
	B.embers(c,M.off(c,p,side,-1.5,sea,-.1),.6,.7)
	var joss=c.actor("brother",0,M.off(c,p,side,-.25),{"face":sea,"pose":"sit"})
	var tam=c.actor("younger",0,M.off(c,p,side,.4,sea,-.04),{"face":sea,"pose":"sit"})
	S.hook(c,M.off(c,p,side,-.95,sea,-.1),c.dir_yaw(side),.98).node.set_meta("post",true)
	c.glow(M.off(c,p,side,-1.2,sea,.3),.8,Color("ff9a48"),.6,3.4,.1)
	var third=c.give(tam,.36,false)
	c.look([joss,tam],K.go(c,p,sea,9.))
	preload("res://stage_way.gd").hide(c,c.g.board.get_node_or_null("Sand crabs"))
	# Two are already up. They climb on their own path, and every shot counts on them.
	var pair=[M.hang(c,K.go(c,p,sea,5.),2.,.55),M.hang(c,K.go(c,p,sea,5.5),2.,.55)]
	var climb={"t":c.t}
	S.drive(c,c.stage,func():
		var k:float=c.t-climb.t
		pair[0].at=K.eye_at(c,M.off(c,p,side,-.5+.08*sin(k*.4),sea,5.),2.1+.075*k)
		pair[1].at=K.eye_at(c,M.off(c,p,side,1.9+.08*sin(k*.37+2.),sea,5.6),1.6+.075*k))
	S.stars(c)
	# 1. Two lights over the sea, and the lens comes up under them.
	M.after(c,2.6,func():c.say("k_1"))
	c.focus(null,0,.02)
	await c.cam(M.line(c,M.off(c,p,side,7.5,sea,10.),.7,K.go(c,p,sea,4.),1.9,{"fov":36}),M.line(c,M.off(c,p,side,2.5,sea,12.5),2.,M.off(c,p,side,.4,sea,2.),1.4,{"fov":36}),4.6,"soft")
	# 2. The two under them. He says it to the sea.
	M.after(c,2.2,func():c.say("k_2"))
	c.focus(joss,0,.03)
	# The village stands close behind them: the lens takes the gap between its roofs.
	var y1:float=M.clear_yaw(c,p,10.4,2.8,c.behind(sea),.7)
	var y0:float=M.clear_yaw(c,p,11.4,4.4,y1+.42,1.6)
	var a=M.line(c,K.go(c,p,Vector2(sin(y0),cos(y0)),11.4),4.6,M.off(c,p,side,.3,sea,2.2),.7,{"fov":35,"side":-.42})
	await c.cam(a,M.line(c,K.go(c,p,Vector2(sin(y1),cos(y1)),10.),2.7,M.off(c,p,side,.3,sea,2.6),.95,{"fov":34,"side":-.42}),5.4,"linear")
	# 3. What it was like to wait: a tree, a moon, and nobody on all that water.
	c.fill(.2)
	# The sky already has its moon here: the one that the kit hangs up goes away.
	var before=c.stage.get_children()
	K.lone_tree(c,{"near":K.go(c,p,side,6.),"light":"","fov":46,"birds":0,"secs":3.9,"flip":true,"seed":1})
	for o in c.stage.get_children():
		if !(o in before) and o is MeshInstance3D and o.mesh is QuadMesh and o.mesh.size.x>20.:
			o.visible=false
			print("SCENE one moon")
	# Only the tree is soft: the sea behind it is sharp, and the moon on it burns less.
	var over:Dictionary=c.resolve(c.move.a)
	var lens0:Vector3=c.eye_of(over)
	c.focus(lens0+(c.w.up(over.p)*(c.w.R+over.base+over.h)-lens0).normalized()*12.,0,.03)
	c.light("night",0,{"night":.86,"sunset":.45,"exposure":.84})
	await c.wait(3.8)
	c.light("night",0,{"night":.86,"sunset":.45,"exposure":1.08})
	# 4. The fire from the water. Small voices.
	c.fill(.45)
	M.after(c,.3,func():c.say("k_3"))
	M.after(c,1.7,func():c.say("k_4"))
	M.after(c,3.6,func():
		c.look(joss,tam)
		c.say("k_5"))
	c.focus(tam,0,.02)
	await c.cam(M.line(c,M.off(c,p,side,.6,sea,14.5),1.8,p,.8,{"fov":34,"side":-.44}),M.line(c,M.off(c,p,side,-2.4,sea,9.8),1.3,M.off(c,p,side,.2),.7,{"fov":33,"side":-.46}),6.8,"soft")
	# 5. The knot. Then a flame, and nobody lets go.
	# Thirteen seconds into this piece it opens up: over all three, from the sea.
	c.music("m_end_m10",.8,1.6)
	c.look([joss,tam],third)
	M.after(c,.3,func():
		c.pose(tam,"offer",.4)
		c.also(tam,"sit",.1))
	M.after(c,.7,func():c.say("k_6"))
	M.after(c,2.,func():
		c.kindle(tam,1.4)
		c.glow(M.off(c,p,side,.5,sea,.4),1.1,Color("ffb35c"),.7,4.2,1.4))
	M.after(c,3.3,func():c.say("k_7"))
	M.after(c,4.1,func():c.look([joss,tam],K.go(c,p,sea,9.)))
	c.focus(null,0,.02)
	await c.cam({"p":p,"h":.5,"yaw":c.behind(sea)-.95,"pitch":13.,"d":9.4,"fov":33,"side":.12},{"yaw":c.behind(sea)-.45,"pitch":24.,"d":11.5,"side":-.06},5.4,"linear")
	# 6. And now it may go: both have hold of it, and then nobody has. Back with it,
	# until there are three over the two of them.
	c.poses["both"]={"la":Vector3(.2,.12,.96),"lf":Vector3(-.3,.62,.72),"ra":Vector3(.2,.12,.96),"rf":Vector3(-.3,.62,.72),"head":-.16}
	M.set_at(c,joss,M.off(c,p,side,.05),(sea+side*.8).normalized(),"both")
	M.set_at(c,tam,M.off(c,p,side,.37),(sea-side*.8).normalized(),"both")
	for who in [joss,tam]:who.step(.01)
	c.look([joss,tam],third)
	third.erase("who")
	third.free=false
	third.power=1.
	third.size=.33
	var t0:float=c.t
	var held={"at":null}
	S.drive(c,c.stage,func():
		var k:float=c.t-t0-HOLD
		if k<=.0 or held.at==null:
			held.at=(joss.hand_point()+tam.hand_point())*.5+c.w.up(p)*.03
			third.at=held.at
			return
		# Slow out of the hands, then on its own way up to the other two.
		var up=smoothstep(-.35,1.25,k/12.)*1.12-.13
		var way:Vector3=K.eye_at(c,M.off(c,p,side,.3+.45*up+.05*sin(k*.5),sea,.25+4.9*up),.62+4.6*maxf(.0,up))
		third.at=(held.at+c.w.up(p)*(.09*k*k)).lerp(way,smoothstep(.2,3.2,k))
		third.size=lerpf(.33,.55,smoothstep(.5,5.,k)))
	M.after(c,HOLD,func():
		B.cue(c,"lantern_go2",p,.4)
		c.pose(tam,"look_up",1.9))
	M.after(c,HOLD+.35,func():c.pose(joss,"look_up",1.5))
	M.after(c,HOLD+1.,func():c.face(tam,(sea-side*.15).normalized()))
	M.after(c,HOLD+1.5,func():c.face(joss,(sea+side*.2).normalized()))
	M.after(c,.2,func():c.say("wonv10"))
	c.focus(third,0,.02)
	# No roof of the village behind the lens on its way back.
	var y3:float=M.clear_yaw(c,p,11.6,3.6,c.behind(sea)+.1,.7)
	await c.cam({"p":p,"h":.75,"yaw":y3+.4,"pitch":9.,"d":7.6,"fov":34},{"yaw":y3,"pitch":12.,"d":11.2,"h":1.9,"fov":43},6.6,"linear")
	# 7. From out at sea: a fire, two men, three lights, and the whole dark island.
	c.focus(null,0,.0)
	c.fill(.2)
	c.light("night",6.,{"night":.94,"sunset":.35,"exposure":1.12})
	# The two stand above the words from the first picture on.
	await c.cam(M.line(c,M.off(c,p,side,-2.6,sea,12.),1.5,K.go(c,p,sea,1.),1.2,{"fov":39}),M.line(c,M.off(c,p,side,1.,sea,21.),5.6,p,2.2,{"fov":38}),5.4,"soft")
