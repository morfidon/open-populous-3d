extends RefCounted
# Two men on one step with a small fire, a night seven winters ago seen from both
# ends, and a joke that took as long to arrive. It has to be funny first.
const S=preload("res://stagecraft.gd")
const K=preload("res://stagecraft_b.gd")
const H=preload("res://stage_home.gd")
const B=preload("res://broll.gd")
const V=preload("res://shots_sf.gd")
const STILLS=[1.5,4.,6.,8.,10.5,13.,15.,17.5,20.,23.,26.,29.,31.,34.,37.,39.,41.,43.]
# Fast enough that the legs really run.
const RUN=1.5
const DUSK={"night":.44,"sunset":.85,"exposure":1.02}
static func run(c):
	var w=c.w
	K.poses(c)
	var p:Vector2=c.meadow(w.CROWN+Vector2(5,-3),2.8,9.)
	K.hold(c,p,10.)
	no_statue(c,p,14.)
	no_song(c)
	# The ring of the mission and the light over it are signs of the game.
	K.lift_gate(c,p,18.)
	# Half a balloon hung in the corner of the first picture.
	S.drive(c,c.stage,func():preload("res://stage_way.gd").hide(c,c.g.climate.balloon))
	c.light("dusk",0,DUSK)
	c.music("m_mid_lamps",.5,.8)
	K.air0(c,"amb_fire_small1",.12)
	c.fill(.8)
	c.hand(.2)
	var yaw=c.open_yaw(p,.4,6.)
	var right=S.right_of(yaw)
	var into=S.into(yaw)
	S.Ground.spot(c,p,2.6)
	c.prop("oracle",p+into*1.6-right*.2,1.95,yaw)
	var plank=S.step_plank(c,p+into*.12,yaw,1.3)
	var f=p-into*.8-right*1.05
	K.embers(c,f,.5,.8)
	S.sparks(c,f,46,4.2,.4)
	worn(plank)
	c.glow(p-into*.5-right*.5,.7,Color("ff9f4e"),.6,3.2,.1)
	# The one who cannot sit still is on the left.
	var tam=c.actor("younger",0,p-right*.128,{"face":-into,"pose":"bench"})
	var joss=c.actor("brother",0,p+right*.128,{"face":-into,"pose":"bench"})
	for who in [tam,joss]:c.sit(who,plank,.12)
	S.stars(c)
	c.look([tam,joss],f)

	# 1. One small fire under a very old stone.
	V.later(c,2.,func():c.say("l9_1"))
	# The mountain is heard before that night is seen, and rolls out under nobody's words.
	V.later(c,4.1,func():c.sound("mountain_split1",null,.7))
	c.focus(null,0,.0)
	await c.cam({"p":p,"h":.9,"yaw":yaw+1.05,"pitch":36.,"d":22.,"fov":34.,"side":.0},{"yaw":yaw+.3,"pitch":13.,"d":11.},4.6,"out")

	# 2. That night, from the water. Two lamps on a shore. One. And then the other.
	var bay=V.lonely_shore(c,c.g.BASE)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	H.clear(c,bay.p,13.)
	var foot:Vector2=bay.p.lerp(bay.edge,.35)
	var post=H.post(c,foot,c.dir_yaw(sea))
	var lamps=[H.hang(c,post.left,.36,true,post.grain),H.hang(c,post.right,.36,true,post.grain)]
	var boat=c.boat(V.off(c,bay.berth,sea,5.5),(side-sea*1.1).normalized(),{"sail":1.,"lantern":false})
	# She lies a hand deeper than an empty hull: water along her planks, not under them.
	B.hands(c).tick(func(_dt):boat.node.position-=boat.node.position.normalized()*.075)
	c.sail(boat,V.off(c,boat.p,(side-sea*1.1).normalized(),3.6),45.,"linear")
	var boy=c.actor("child",0,boat.p,{"cloth":Color(.035,.21,.19),"size":.2})
	c.board(boy,boat,0)
	c.look(boy,foot)
	# On the land side of the post: he ran through it.
	var then=c.actor("brother",0,V.off(c,foot,sea,-.4,side,-.6),{"face":side,"size":.272})
	then.star=true
	c.light("night",0,{"night":.84,"sunset":.45,"vent":.35,"dry":.2,"exposure":1.12})
	c.light("night",6.,{"night":.5,"sunset":1.,"vent":1.,"dry":.4,"exposure":1.08})
	V.later(c,.9,func():c.say("l9_2"))
	var start:Vector2=then.p
	V.later(c,1.6,func():
		c.douse(lamps[1],.2)
		await dash(c,then,V.off(c,foot,sea,-.7,side,.6),RUN)
		await dash(c,then,V.off(c,foot,sea,.1,side,.5),RUN)
		c.douse(lamps[0],.2))
	await c.cam(V.see(c,V.off(c,boat.p,sea,8.6,side,4.2),3.4,V.off(c,boat.p,sea,-3.2,side,-.4),1.5),V.see(c,V.off(c,boat.p,sea,11.4,side,7.2),5.4,V.off(c,boat.p,sea,-3.4),1.3),6.6,"linear")

	# 3. The same minute from the land, under the burning sky: a man who runs, and
	# stops, and comes back to do it properly.
	for row in lamps:
		row.flame=1.
		row.lit=1.
	then.token+=1
	then.moving=false
	then.p=start
	# From the land the sail stands beside the two lamps, not behind them.
	boat.p=V.off(c,boat.p,side,2.7,sea,.6)
	c.sail(boat,V.off(c,boat.p,(side-sea*.3).normalized(),3.6),45.,"linear")
	c.face(then,side,true)
	var away=V.off(c,foot,sea,-3.4,side,2.6)
	V.later(c,.2,func():
		await c.wait(.5)
		c.douse(lamps[1],.15)
		await dash(c,then,V.off(c,foot,sea,-1.,side,1.),RUN)
		await dash(c,then,V.off(c,foot,sea,.1,side,.5),RUN)
		c.douse(lamps[0],.15)
		await c.wait(.4)
		await dash(c,then,away,RUN))
	V.later(c,.5,func():
		await c.say("l9_3")
		c.say("l9_4"))
	falling(c,foot)
	await c.cam(V.see(c,V.off(c,foot,sea,-11.6,side,-4.6),4.6,V.off(c,foot,sea,2.),.5),V.see(c,V.off(c,foot,sea,-11.2,side,3.),6.,V.off(c,foot,sea,2.4),.3),6.4,"linear")

	# 4. An empty house. No lamp burning in it.
	then.set_visible(false)
	var home:Vector2=H.flat_spot(c,V.off(c,foot,sea,-5.),1.6,[[foot,1.2]],8.)
	var yard=c.dir_yaw(sea)
	c.clear(home,5.)
	H.two_doors(c,home,yard).pane.emission_enabled=false
	falling(c,V.off(c,home,sea,3.))
	V.later(c,.3,func():c.say("l9_5"))
	await c.cam({"p":home,"h":.8,"yaw":yard+.7,"pitch":9.,"d":9.5,"fov":34.},{"yaw":yard+.15,"pitch":22.,"d":14.},3.8,"linear")

	# 5. Back. From beside the two of them: the valley he brought everybody through.
	c.light("dusk",0,DUSK)
	var open=out_to(c,p,into)
	V.later(c,.3,func():
		await c.say("l9_6")
		await c.say("l9_7","","",.7)
		c.pose(tam,"laugh",1.2,.4)
		c.also(tam,"bench",.2)
		await c.say("l9_8","","",.1)
		await mirth(c,tam,4.5,"r")
		c.pose(tam,"bench",.9))
	c.focus(null,0,.0)
	await c.cam({"p":p,"h":.8,"yaw":yaw+open*.75,"pitch":9.,"d":13.5,"fov":34.},{"yaw":yaw+open*.4,"pitch":18.,"d":18.},6.9,"linear")

	# 6. The laughing goes up with the sparks. By now they hold each other up.
	V.later(c,.4,func():c.say("l9_9"))
	V.later(c,1.8,func():
		c.face(tam,(-into+right*.35).normalized())
		c.face(joss,(-into-right*.35).normalized())
		# It ends with his sentence: nobody laughs on without a sound.
		await mirth(c,joss,2.5,"l")
		c.pose(joss,"bench",.9))
	await c.cam({"p":p,"h":.5,"yaw":yaw-.55,"pitch":8.,"d":9.5,"fov":34.,"side":.38},{"yaw":yaw+.2,"pitch":27.,"d":17.,"h":1.4,"side":.3},5.2,"in")

	# 7. And then the other sentence begins, and a line of red comes over the hill.
	c.pose([tam,joss],"bench",1.)
	c.face([tam,joss],-into)
	c.look([tam,joss],f)
	# Stone and watchtower keep to the right of the picture: the two, their fire and
	# the whole hill the red ones come over are free.
	var foe=(-into*4.2-right*9.).normalized()
	var front=Vector2(-foe.y,foe.x)
	# People with red lamps, still behind the edge of the hill for the highest lens.
	var line=behind(c,p,foe,front,B.eye_at(c,V.off(c,p,foe,-12.4,front,.3),6.6),-3.)
	for row in line:
		row.who=c.actor("person",1,row.from,{"face":-foe})
		c.give(row.who,.24).red=true
	c.cam(V.see(c,V.off(c,p,foe,-10.6,front,-1.6),3.4,V.off(c,p,foe,3.,front,-2.4),.7),V.see(c,V.off(c,p,foe,-12.4,front,.3),6.6,V.off(c,p,foe,6.,front,-4.1),.6),8.4,"linear")
	c.focus(p,0,.0)
	await c.wait(.5)
	c.say("l9_10")
	await c.wait(.3)
	# The horn takes the end of his sentence, and the music with it.
	await c.until(func():return c.voice_until<c.t,8.)
	c.music("m_still_dread",.6,.3)
	K.cue(c,"horn_cut1",null,1.4)
	for row in line:dash(c,row.who,row.to,row.pace)
	c.look([tam,joss],V.off(c,p,foe,12.))
	c.light("dusk",1.5,{"night":.4,"sunset":1.,"exposure":.98})
	# Up, and off the plank they sat on.
	c.pose([tam,joss],"stand",.35)
	for who in [tam,joss]:step_off(c,who,who.p-into*.4,foe)
	await c.wait(2.6)

# Where a line of people starts so that no head and no lamp shows from `eye`, and
# where each of them runs to. Nobody's way leads through a tree.
static func behind(c,p:Vector2,foe:Vector2,front:Vector2,eye:Vector3,aside:float=.0)->Array:
	var trees=[]
	for o in c.w.props:
		if !o.small and !o.has("staged") and (o.kind==c.w.trees or o.kind==c.w.oak):trees.append([o.p,o.p,.0])
	for o in c.g.climate.woods:
		if is_instance_valid(o.node) and o.node.visible:trees.append([o.p,o.p,.0])
	var out=[]
	var done=false
	for n in 39:
		# A lane with a tree in it moves a little to either side.
		var i=n/3
		if n%3==0:done=false
		if done:continue
		var x=aside+(i-6)*1.05+.3*sin(i*2.1)+[.0,.35,-.35][n%3]
		var d=8.
		while d<26. and !covered(c,eye,V.off(c,p,foe,d,front,x),.46):d+=.25
		if d>=26.:continue
		d+=.3+.25*absf(sin(i*1.7))
		var from=V.off(c,p,foe,d,front,x)
		var to=V.off(c,p,foe,d-5.2,front,x)
		var free=true
		for k in 14:
			var q=from.lerp(to,k/13.)
			if c.w.altitude(q)<.12 or S.Ground.away(q,trees)<.7:free=false
		done=free
		if free:out.append({"from":from,"to":to,"pace":RUN*(.94+.12*absf(sin(i*3.3)))})
	print("LINE ",out.size()," of 13, trees ",trees.size())
	return out

# c.walk() in a hurry only strolls faster, and above its fastest step the feet slide.
# Here the legs go over into a real run as soon as the body is quick enough.
static func dash(c,who,to:Vector2,pace:float):
	if c.dead:return
	to=S.Ground.foothold(c.w,to)
	who.token+=1
	var mine=who.token
	who.boat=null
	who.lift=.0
	who.moving=true
	while who.rising() and !c.dead and !c.fast and who.token==mine:await c.beat
	var now=.0
	while !c.dead and who.token==mine:
		if c.fast:
			who.p=to
			break
		var d:Vector2=to-who.p
		var left=d.length()
		if left<.012:break
		now=move_toward(now,pace*clampf(left/.24,.3,1.),c.lapse*2.8)
		who.go(who.step_kind(now))
		who.anim.speed_scale=who.tempo(now,who.clip=="Running")
		if left>.06:who.goal_yaw=atan2(d.x,d.y)
		who.p=who.p.move_toward(to,now*c.lapse)
		await c.beat
	if who.token!=mine or c.dead:return
	who.moving=false
	who.anim.speed_scale=1.
	who.go("idle")

# Does the ground hide a point h over q from the eye?
static func covered(c,eye:Vector3,q:Vector2,h:float)->bool:
	var goal=B.eye_at(c,q,h)
	for k in range(20,98):
		var v=eye.lerp(goal,k/100.)
		if v.length()<c.w.R+c.w.altitude(c.w.coords(v)):return true
	return false

# From beside them, on the side where the land falls away: the stone in profile, the
# fire, the two, and the lights of the valley behind.
static func out_to(c,p:Vector2,into:Vector2)->float:
	var side=Vector2(-into.y,into.x)
	var right=.0
	for d in [8.,13.,18.]:right+=(c.w.altitude(p+side*d)-c.w.altitude(p-side*d))*.5
	# Never through a watchtower: what stands between the lens and the two counts most.
	for o in c.w.occupied:
		if float(o[1])<.5:continue
		for d in [6.,9.,12.,15.]:
			for s in [-1.,1.]:
				if o[0].distance_to(p+side*d*s)<float(o[1])+2.2:right-=5.*s
	return 1.62 if right>.0 else -1.62

# Grey flakes out of a red sky.
static func falling(c,p:Vector2):
	B.falling(c,B.hands(c),p,120,true,{"light":.15})

static func step_off(c,who,to:Vector2,then:Vector2):
	await c.walk(who,to,false,.55)
	if !c.dead and is_instance_valid(who.node):c.face(who,then)

# Another stone of this mission stands behind the oracle and looked over its
# shoulder. Only its body goes, and it is back with everybody else.
static func no_statue(c,p:Vector2,r:float):
	var all=c.g.worship
	if !all or !all.view:return
	for s in all.vigils.stones:
		var v=all.view.rows.get(s.id)
		if v==null or s.p.distance_to(p)>r or !is_instance_valid(v.mesh) or !v.mesh.visible:continue
		c.hidden_units.append([v.mesh,true])
		v.mesh.visible=false

# Laughing as one sees it from a hill: the head thrown back, the chest shaking,
# now and then doubled over for a moment, and the outer hand slapping the thigh.
static func mirth(c,who,secs:float,hand:String):
	var id="mirth%d"%who.serial
	var row=c.poses.laugh_up.duplicate()
	c.poses[id]=row
	c.pose(who,id,.6)
	c.also(who,"bench",.2)
	var t0=c.t
	while c.running() and c.t<t0+secs:
		var x=c.t-t0
		var turn=fposmod(x+.7*who.serial,3.2)
		var fold=smoothstep(2.,2.4,turn)*(1.-smoothstep(2.8,3.2,turn))
		var ha=sin(x*TAU*3.4+who.serial)
		row.spine=lerpf(-.2,.3,fold)+.05*ha
		row.head=lerpf(-.5,.05,fold)+.07*ha
		var down=smoothstep(-.5,.5,sin(x*TAU*1.25))
		row[hand+"a"]=Vector3(.4,lerpf(-.3,-.62,down),.62)
		row[hand+"f"]=Vector3(-.15,lerpf(.3,-.5,down),.8)
		who.lift=.007*absf(ha)*(1.-smoothstep(secs-.7,secs,x))
		await c.beat
	who.lift=.0

# Round his back to the shoulder blade, wherever the laughing takes it.
static func round_him(who)->Callable:
	return func():
		if !is_instance_valid(who.node):return null
		var b:Basis=who.node.global_basis.orthonormalized()
		var chest:Vector3=who.rig.global_transform*who.rig.get_bone_global_pose(who.chest).origin
		return chest+b.y*.05-b.z*.06-b.x*.03

# The long table's bench is painted red. This one is old wood.
static func worn(o:Node3D):
	for m in o.find_children("*","MeshInstance3D",true,false):
		if !(m.material_override is StandardMaterial3D):continue
		var mat=m.material_override.duplicate()
		mat.albedo_color=Color(.45,.92,1.25)
		mat.roughness=1.
		m.material_override=mat

# The singing stone of the mission glows from far behind the hills: a loose orange
# ball in the evening clouds. It is a sign of the game and not of this story.
static func no_song(c):
	var dark=K.Dark.new()
	for o in c.g.board.get_children():
		if o.name in ["SongHaze","SongHeart","SongLight"]:dark.rows.append([o,o.position])
	print("SCENE song lights ",dark.rows.size())
	c.stage.add_child(dark)
