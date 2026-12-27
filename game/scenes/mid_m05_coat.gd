extends RefCounted
# A coat on a hill. Two small men, a great deal of sky, and what each of them
# still sees: the beach of that morning, the two lamps of that night.
#   1  0.0  the last sun behind the mark on the hill, two men come up to it
#   2  4.7  "that first morning": grey surf, a broken hull, nobody
#   3 10.1  from high above the mound down to the grass beside them
#   4 20.1  two lamps on a post above a black sea. They go out, and the tune turns
#   5 26.9  past the dark post, over the water: one small light, still out there
#   6 31.5  the hill at nightfall, from the two of them out to the whole sea
const S=preload("res://stagecraft.gd")
const H=preload("res://stage_home.gd")
const B=preload("res://broll.gd")
const X=preload("res://broll_sd.gd")
const STILLS=[1.5,4.4,5.5,9.8,11.,19.5,21.6,26.2,28.6,31.,33.,37.]
static func run(c):
	var g=c.g
	var top:Vector2=c.w.CROWN
	# A grass bank above open water, as high as the island gives.
	var bay=S.stage_shore(c,top,8.,36.,false)
	# As near the edge as the ground still lies level.
	var p:Vector2=bay.crest
	for i in 24:
		var q=bay.crest+bay.sea*i*.12
		if c.w.altitude(q+bay.sea*1.15)<c.w.altitude(bay.crest)-.34:break
		p=q
	var view:Vector2=bay.sea
	S.clear(c,p,10.)
	c.clear(p,24.,false)
	# The next island lies under the horizon: of its trees only the crowns showed, loose
	# in the sky beside the two men.
	for o in c.w.props.duplicate():
		if str(o.kind.resource_path if o.kind is Resource else o.kind).get_file() in ["tree.glb","oak.glb"] and B.gap(c,p,o.p)>19. and B.gap(c,p,o.p)<30. and B.bear(c,p,o.p).dot(view)>.9:c.clear(o.p,.1)
	X.bare(c,p,12.)
	# The gate and the stone of the hill stand where the picture has to stay empty.
	load("res://stagecraft_b.gd").lift_gate(c,p,14.)
	X.no_stones(c,p,16.)
	S.dim_braziers(c,p,20.)
	c.light("late",0,{"sunset":.72,"dry":.2,"exposure":.88})
	c.music("m_still_cold",.92,.8)
	S.place(c,"amb_summit",.17)
	c.fill(.6)
	var yaw=c.behind(view)
	var right=S.right_of(yaw)
	S.Ground.green(c,[[p-right*4.2-view*2.2,p-right*.6-view*.2,1.1],[p-view*.8,p+right*.7+view*.2,1.1]],3.,c.w.altitude(p))
	# The mound lies along the view, the collar toward the sea.
	S.flatten(c,p,yaw,Vector2(1.2,1.7))
	var grave=S.mound(c,p,yaw)
	dye(c)
	# The two lamps he talks about. Nobody has lit them again.
	for k in 2:S.tie(c,c.lamp(p,.0,[.27,.25][k],false),grave.pegs[k],Vector3.ZERO,.02)
	c.cast_role("corin",{"rig":"guard","size":.296,"cloth":Color(.05,.09,.2),"stoop":.08,"pace":.8})
	var corin=c.actor("corin",0,p-right*2.5-view*1.35,{"face":right})
	var joss=c.actor("brother",0,p-right*4.1-view*2.1,{"face":right})
	S.stars(c)
	# 1. Up the last of the hill.
	c.hand(.15)
	var far=B.hands(c)
	B.pass_by(c,far,p,{"dir":view,"sign":1.,"seed":1,"secs":7.},9.,2,2.2)
	c.focus(null,0,.04)
	c.cam({"p":p-right*.9,"yaw":yaw-.50,"pitch":8,"d":18.,"h":.7,"fov":34,"side":-.10},{"p":p-right*.3+view*.6,"yaw":yaw-.06,"pitch":15,"d":16.5,"side":.0},4.7,"linear")
	c.walk(corin,p+right*.62-view*.45,false,.66)
	c.walk(joss,p-right*.56-view*.40,false,.62)
	await c.wait(3.1)
	c.say("c5_1")
	await c.wait(1.6)
	# 2. What he found, and what he did not find.
	c.light("dawn",0,{"night":.16,"rain":.28,"sunset":.38,"exposure":.95})
	c.fill(.4)
	c.sound("tide1",null,.4)
	await B.surf(c,{"near":g.gates[0].p if g.gates.size() else g.BASE,"light":"","secs":5.4,"wreck":true,"birds":1})
	# 3. A brother's coat. From above it is only a dark spot in the grass.
	c.light("late",0,{"sunset":.80,"dry":.2,"exposure":.86})
	c.fill(.6)
	home(corin,p+right*.62-view*.45,p)
	home(joss,p-right*.56-view*.40,p)
	c.pose(corin,"hold",.1)
	c.pose(joss,"look_down",.1)
	c.focus(null,0,.03)
	c.cam({"p":p+view*.4,"yaw":yaw+.85,"pitch":72,"d":14.,"h":.0,"fov":34},{"p":p+view*1.2,"yaw":yaw+.30,"pitch":14,"d":11.5,"h":.5,"side":.05},10.,"soft")
	await c.wait(.5)
	c.say("c5_2")
	await c.wait(1.6)
	c.pose(joss,"kneel",1.7)
	c.look(corin,p+view*9.)
	await c.wait(2.8)
	c.say("c5_3")
	await c.wait(5.1)
	# 4. The post at home, that night. Two lamps are a lot of light in such a dark.
	# On the same beach, and on the same spot of it, as in the first picture of the game.
	var cove=S.stage_shore(c,g.BASE)
	var head:Vector2=cove.p.lerp(cove.edge,.35)
	var o=X.wish(c,g.BASE,{"dir":cove.sea})
	S.clear(c,head,9.)
	X.no_towers(c,head,16.)
	c.clear(head,16.,false)
	c.light("night",0,{"night":.80,"rain":.55,"sunset":.10,"exposure":1.12})
	B.lit(c)
	c.fill(.3)
	S.place(c,"amb_shore_night",.15)
	var post=H.post(c,head,c.dir_yaw(o.dir)+.25,1.2)
	var lamps=[H.hang(c,post.left,.5,true,post.grain),H.hang(c,post.right,.5,true,post.grain)]
	for l in lamps:l.power=1.
	var shine=c.glow(head+o.dir*.3,1.1,Color("ffab57"),.9,3.6,.1)
	var across=B.left(o.dir)
	var ground:float=maxf(.0,c.w.altitude(head))
	var stand=[B.go(c,B.go(c,head,o.dir,-7.2),across,2.6),B.go(c,B.go(c,head,o.dir,-6.4),across,-.4)]
	var up=[]
	for q in stand:up.append(maxf(ground+1.7-maxf(.0,c.w.altitude(q)),.6))
	B.open_way(c,stand[0],stand[1],o.dir,7.,1.8)
	var sky=B.hands(c)
	# One flash, as the first lamp goes: its thunder rolls behind the words, not over them.
	B.thunder(c,sky,B.go(c,head,o.dir.rotated(-.22),21.),B.eye_at(c,stand[0],up[0]),5.3,5,.8)
	c.focus(null,0,.03)
	c.cam(X.eye(c,stand[0],up[0],B.go(c,head,o.dir,1.2),.95,{"fov":34.,"side":.10}),X.eye(c,stand[1],up[1]+.35,B.go(c,head,o.dir,1.2),.95,{"fov":34.,"side":-.06}),7.3,"linear")
	await c.wait(.3)
	c.say("c5_4")
	await c.wait(4.2)
	c.say("c5_5")
	# The one turn of the music: here he understands what he did.
	c.music("m_mid_coat",.55,1.6)
	await c.wait(.55)
	c.douse(lamps[0],.4)
	await c.wait(.8)
	c.douse(lamps[1],.4)
	if shine:
		shine.rate=2.
		shine.energy=.0
	await c.wait(1.5)
	# 5. A bad night. And he was still out there.
	o=X.wish(c,g.BASE,{"seed":0})
	across=B.left(o.dir)
	var w=B.water(c,o,20.,2.)
	var sea=B.hands(c)
	var b=c.boat(B.go(c,B.go(c,w,o.dir,15.),across,1.3),across.rotated(2.7),{"sail":.35,"lantern":true})
	sea.own(b)
	var boy=c.actor("younger",0,b.p)
	c.board(boy,b,0)
	sea.own(boy)
	c.sail(b,B.go(c,b.p,across.rotated(2.7),4.),9.,"linear")
	B.thunder(c,sea,B.go(c,w,o.dir.rotated(.12),24.),B.eye_at(c,w,1.4),2.75,8,.7)
	c.focus(b,0,.03)
	c.cam(B.horizon(c,B.go(c,w,o.dir,-2.),2.9,o.dir.rotated(.10),{"far":17.,"lift":1.5,"fov":34.}),B.horizon(c,B.go(c,w,o.dir,2.),3.6,o.dir.rotated(-.04),{"far":17.,"lift":-.5,"fov":34.}),4.6,"linear")
	await c.wait(.15)
	c.say("c5_6")
	await c.wait(4.45)
	# 6. The same sea, all these years later, and one lamp on it.
	S.place(c,"amb_summit",.17)
	c.light("dusk",0,{"night":.18,"sunset":.95,"exposure":.92})
	c.light("blue",8.,{"night":.45,"sunset":.7,"exposure":.98})
	c.fill(.25)
	c.look([corin,joss],p+view*12.)
	c.pose(joss,"kneel_low",.1)
	c.focus(null,0,.03)
	c.cam({"p":p+view*.3,"yaw":yaw+.24,"pitch":13,"d":14.5,"h":.7,"fov":34,"side":-.05},{"p":p+view*3.4,"yaw":yaw-.16,"pitch":25,"d":20.,"h":.5},6.6,"linear")
	# The first light over the water since then: one boat with a lamp. Whole from the
	# first moment, on this side of the curve of the sea, and clear of the post.
	var late=c.boat(B.go(c,p,view,11.)+right*.1,right,{"size":.8,"lantern":true})
	c.board(c.actor("guardian",0,late.p),late,2)
	c.sail(late,late.p+right*1.8,9.,"linear")
	await c.wait(1.5)
	await c.say("c5_7")
	await c.wait(2.2)

# Red cloth on dark earth reads as embers from up there. The coat has the blue-green
# of the shirt its boy wears in the boat.
static func dye(c):
	for o in c.stage.get_children():
		var m=o.material_override if o is MeshInstance3D else null
		if !(m is ShaderMaterial) or m.shader.resource_path!="res://stage_coat.gdshader":continue
		var s=Shader.new()
		s.code=m.shader.code.replace("vec3(.24,.075,.045),vec3(.34,.13,.07)","vec3(.06,.18,.22),vec3(.11,.27,.31)").replace("vec3(1.35,1.15,1.1)","vec3(1.05)").replace("vec3(.17,.06,.04)","vec3(.03,.08,.10)")
		m.shader=s

# On a cut everybody stands where they were going.
static func home(a,q:Vector2,to:Vector2):
	a.token+=1
	a.moving=false
	a.go("idle")
	a.anim.speed_scale=1.
	a.p=q
	a.c.face(a,to,true)
	a.place()
