extends RefCounted
# A stormy night by the hearth, and a sail that is unrolled on the grass: the very
# cloth that flies in end_m03.gd. The patch is not shown large, the lens shows
# where it was sewn: on the water, by somebody in a hurry.
#   1 out of the storm down to one fire    2 the blue opens under the lens
#   3 a boat in the weather, long ago      4 away and up: one warm ring in the dark,
#     and what is to be done with the cloth
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")
const E=preload("res://early_shots.gd")
const Home=preload("res://stage_home.gd")
const Shore=preload("res://m08_shore.gd")
const STILLS=[2.6,5.2,7.4,9.6,11.6,14.6,17.2,19.,21.4,23.]
static func run(c):
	var fire=S.home_fire(c)
	Home.clear(c,fire,8.)
	# This night has five people and one man in a boat. Whoever else is camped or
	# posted on the slopes is not in the picture; the trees stay.
	nobody_else(c,fire,30.)
	# In the rain only the flame is left of a tower far away: a light in the open sky.
	for post in c.g.climate.towers:
		if S.S_TESTS:print("SCENE tower ",(post.p-fire).snappedf(.1)," far ",snappedf(B.gap(c,fire,post.p),.1))
		if B.gap(c,fire,post.p)<14.:continue
		for o in [post.tower,post.node]:
			if !is_instance_valid(o) or !o.visible:continue
			c.hidden_units.append([o,true])
			o.visible=false
		E.bury(c,post.node)
	c.light("storm",0,{"night":.52,"sunset":.24,"exposure":1.24})
	c.music("mu_mid_blue",.8,.6)
	# The piece breathes in for a second before its first note.
	if is_instance_valid(c.song):c.song.seek(.6)
	S.place(c,"amb_fire_small",.2)
	var yaw=c.open_yaw(fire,.1,8.5)
	var into=S.into(yaw)
	var right=S.right_of(yaw)
	S.Ground.green(c,[[fire-right*1.8,fire+right*2.4,1.6],[fire,fire+into*2.6,1.5]])
	var blaze=c.fire(fire+into*1.75-right*.3,1.05)
	if blaze:
		blaze.view.light.shadow_bias=.02
		blaze.view.light.shadow_normal_bias=.2
	c.glow(fire+into*.5,1.3,Color("ff9b4a"),1.2,5.)
	var p=fire-into*.05
	S.flatten(c,p,yaw,Vector2(2.6,1.3))
	var cloth=S.sail(c)
	# Down on the grass on all four sides, whichever way the ground falls.
	var bed=Shore.lie(c.w,Transform3D(c.w.frame(p).rotated(c.w.up(p),yaw),c.w.spot(p)),1.25,.56)
	var b:Basis=bed.basis
	cloth.node.transform=Transform3D(Basis(b.x,-b.z,b.y)*Basis.from_scale(Vector3.ONE*.82),bed.origin+b.y*.045)
	cloth.mat.set_shader_parameter("flat_",1.)
	cloth.mat.set_shader_parameter("wet",1.)
	cloth.mat.set_shader_parameter("roll",.97)
	var mend=p+right*.90-into*.16
	var her=c.actor("woman",0,p-right*1.7+into*.2,{"cloth":Color(.46,.40,.26),"face":right})
	var joss=c.actor("brother",0,p+right*2.9+into*1.1,{"face":-right})
	var folk=[c.actor("child",0,p+right*.75+into*2.45,{"face":p,"pose":"sit"}),c.actor("elder",0,p-right*1.45+into*2.1,{"face":p,"pose":"sit"}),c.actor("woman",0,p+right*1.55+into*1.95,{"face":p,"pose":"sit"})]
	c.look(folk,p)
	S.stars(c)
	c.hand(.35)
	# 1. Out of the clouds down to the only light there is.
	var h=B.hands(c)
	E.squall(c,h,fire,into,[1.1],4,1.2)
	far_roll(c,1.1,.45)
	c.focus(fire,0,.04)
	await c.cam({"p":fire,"h":.3,"yaw":yaw-.85,"pitch":58.,"d":30.,"fov":36,"side":.0,"rise":.0},{"yaw":yaw-.30,"pitch":24.,"d":13.5,"side":.12},4.2,"out")
	# 2. It opens, and the lens turns over it: water, a boat, one house, two, three.
	h=B.hands(c)
	S.fly(c,cloth,"roll",.97,.0,3.6)
	kneel_at(c,her,p+right*.2+into*.98,mend,"kneel",.0)
	c.focus(p,0,.0)
	c.cam({"p":p+into*.5,"h":.1,"yaw":yaw+.42,"pitch":70.,"d":8.6,"fov":32,"side":.0,"rise":.0},{"yaw":yaw-.20,"pitch":44.,"d":9.8},6.2,"inout")
	kneel_at(c,joss,mend+right*.62+into*.25,mend,"kneel_offer",.3)
	await c.wait(2.7)
	c.look(her,joss)
	await c.say("b3_1","","",.45)
	# 3. Seven winters ago, or last night: one man alone, weather behind him, and he
	# does not wait for it.
	h=B.hands(c)
	c.light("storm",0,{"night":.42,"sunset":.55,"exposure":1.04})
	var row=B.begin(c,{"near":fire,"light":""},"")
	var from:Vector2=B.water(c,row,13.,2.4)
	var way=B.bear(c,from,B.go(c,from,row.dir,8.))
	var o=c.boat(B.go(c,from,way,2.),way,{"size":1.1,"sail":.9,"lantern":true})
	h.own(o)
	var lone=c.actor("person",0,o.p,{"cloth":Color(.035,.30,.27)})
	c.board(lone,o,2)
	h.own(lone)
	E.voyage(c,o,B.go(c,from,way,2.),B.go(c,from,way,11.),7.6,"in")
	# The stroke comes when both have said their words: no thunder over a line.
	E.squall(c,h,B.go(c,from,way,3.),B.left(way),[5.75],4,1.2,-1.)
	far_roll(c,5.75,.45)
	E.gulls(c,h,B.go(c,from,way,4.),way.rotated(.4),12.,7.,2.6,2)
	c.focus(o,0,.03)
	var by=c.behind(B.left(way))
	c.cam({"p":o,"h":.45,"yaw":by+.55,"pitch":10.5,"d":13.8,"fov":34,"side":.26,"rise":-.10},{"yaw":by+1.15,"pitch":18.,"d":21.,"side":.10,"rise":.0},7.1,"inout")
	await c.wait(.3)
	await c.say("b3_2")
	await c.say("b3_3","","",1.45)
	# 4. He is still on his knees by it. The lens goes up into the storm, until the
	# fire is one spark on the whole dark island.
	h=B.hands(c)
	c.light("storm",0,{"night":.52,"sunset":.24,"exposure":1.24})
	c.light("storm",6.,{"night":.60,"rain":.5,"sunset":.26,"exposure":1.20})
	E.set_at(c,joss,mend+right*.62+into*.25,mend,"kneel_low")
	E.set_at(c,her,mend+right*.95+into*.95,joss)
	E.squall(c,h,fire,into,[],4,1.4,-1.)
	c.focus(fire,0,.0)
	c.cam({"p":p+into*.4,"h":.2,"yaw":yaw+.75,"pitch":18.,"d":10.2,"fov":34,"side":.36,"rise":-.06},{"yaw":yaw-.10,"pitch":46.,"d":27.,"side":-.10,"rise":.0},7.1,"inout")
	late_walk(c,her,1.4,mend+right*.98+into*.45)
	await c.wait(.7)
	await c.say("b3_4","","",.1)
	# Where the cloth goes now.
	c.task("v3g",false)
	await c.wait(2.7)

# The thunder that belongs to a stroke `when` seconds from now, from further off.
static func far_roll(c,when:float,share:float):
	await c.wait(when+.5)
	var until0=c.t+.5
	while c.running() and c.t<until0:
		for s in c.streams:
			if !is_instance_valid(s) or s.has_meta("far") or !s.has_meta("full") or !"thunder_far" in s.stream.resource_path:continue
			s.set_meta("far",true)
			s.set_meta("full",s.get_meta("full")*share)
			s.volume_linear*=share
			return
		await c.beat

# Up to a place, and only then down on the knees.
static func kneel_at(c,a,q:Vector2,to:Vector2,pose:String,late:float):
	await c.wait(late)
	await c.walk(a,q)
	c.face(a,to)
	c.pose(a,pose,.9)

static func late_walk(c,a,late:float,q:Vector2):
	await c.wait(late)
	c.walk(a,q)

static func nobody_else(c,p:Vector2,r:float):
	var n=0
	var camps=c.g.omens.view
	if is_instance_valid(camps) and camps.visible:
		c.hidden_units.append([camps,true])
		camps.visible=false
		n+=1
	for m in c.g.board.find_children("*","Skeleton3D",true,false):
		if c.stage.is_ancestor_of(m) or !m.is_visible_in_tree() or B.gap(c,p,c.w.coords(m.global_position))>r:continue
		var body=m.get_parent()
		if !(body is Node3D):continue
		c.hidden_units.append([body,true])
		body.visible=false
		n+=1
	print("SCENE strangers out of the picture ",n)
