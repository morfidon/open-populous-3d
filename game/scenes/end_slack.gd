extends RefCounted
# The last duel. The sea has stopped, one side is left standing, and the two
# Navigators are alone in the ring. She does not cheer. She holds out her hand,
# they send up one light, and a light for everyone who fell follows it, a true
# count, red and blue together. Then the water comes home.
#   1  0.0  a sea like glass, two boats without wind
#   2  5.0  down from the sky into the ring
#   3 11.2  against the last light: a hand, a lamp between two crowds
#   4 18.6  up with the lanterns, red and blue
#   5 25.2  the first wave runs up an empty beach
#   6 29.6  the same two boats side by side, with wind, under all those lights
# Quiet music lies under the glass sea; the piece of the ending comes in when the
# first light leaves her hands.
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")
const X=preload("res://broll_sd.gd")
const Frame=preload("res://stage_frame.gd")
const STILLS=[1.5,4.8,6.5,11.,12.5,18.,20.,25.,27.,29.5,31.,36.]

# Four of ours go over to theirs, one after the other.
static func join(c,ours:Array,theirs:Array,spot:Vector2,over:Vector2,side:Vector2):
	var taken=[]
	for i in mini(4,mini(ours.size(),theirs.size())):
		var q=Frame.room(c,ours[i],spot+over*(1.7+.3*i)+side*(1.2-.8*i),taken)
		taken.append(q)
		Frame.go(c,ours[i],q)
		await c.wait(.9)

# The circles on the ground belong to the game. Their views light them again every
# frame, so they wait inside the planet until the scene is over.
static func no_rings(c,p:Vector2,r:float):
	var all=c.g.worship
	if !all or !all.view:return
	var rows=[]
	for s in all.vigils.stones:
		var v=all.view.rows.get(s.id)
		if v==null or B.gap(c,s.p,p)>r:continue
		for o in [v.ring,v.root,v.soil]:rows.append(o)
	if all.slack_view:rows.append(all.slack_view.ring)
	rows=rows.filter(func(o):return is_instance_valid(o))
	for o in rows:c.hidden_units.append([o,o.visible])
	var dark=load("res://stagecraft_b.gd").Dark.new()
	dark.rows=rows.map(func(o):return [o,o.position])
	c.stage.add_child(dark)
	print("SCENE rings put away ",rows.size())

static func run(c):
	var g=c.g
	var s=g.worship.slack.s if g.worship else {}
	var ground:Vector2=s.get("p",c.w.CROWN)
	var fallen=0
	for list in s.get("ids",[]):
		for id in list:
			var u=g.by_id(id)
			if u==null or u.hp<=.0:fallen+=1
	fallen=clampi(fallen,12,60)
	var d:Vector2=g.RED-g.BASE
	d.x=wrapf(d.x,-c.w.span*.5,c.w.span*.5)
	var over=d.normalized()
	var side=Vector2(-over.y,over.x)
	var spot=c.meadow(ground+side*2.,2.,9.)
	c.Ground.green(c,[[spot-over*4.,spot+over*4.,2.5]])
	c.clear(spot,12.)
	c.light("dusk",0)
	c.music("m_still_hope",1.2,.3)
	X.bare(c,spot,14.)
	X.no_stones(c,spot,16.)
	no_rings(c,spot,30.)
	load("res://stagecraft_b.gd").lift_gate(c,spot,18.)
	c.clear(spot,24.,false)
	var hero=c.actor("navigator",0,spot-over*2.6,{"face":over})
	var rival=c.actor("navigator",1,spot+over*.27,{"face":-over,"pose":"kneel_low"})
	var kinds=["guardian","slinger","guardian","mender","villager","guardian","woman"]
	var ours=c.crowd(11,spot-over*3.9,1.7,{"face":over,"roles":kinds,"gap":.62})
	var theirs=c.crowd(9,spot+over*4.,1.6,{"face":-over,"team":1,"roles":kinds,"gap":.62,"pose":"look_down"})
	S.stars(c,[hero,rival])
	var yaw=c.open_yaw(spot,c.behind(over)+PI*.5,9.)
	# 1. Nothing moves on the whole sea.
	S.place(c,"amb_glass_sea",.2)
	var o=X.wish(c,ground,{"seed":0})
	var w=B.water(c,o,18.,2.2)
	var h=B.hands(c)
	c.hand(.1)
	c.focus(null,0,.02)
	# A boat of each side, sails down, exactly where the wind left them.
	var side0=B.left(o.dir)
	var calm=[]
	for k in 2:
		var b=c.boat(B.go(c,B.go(c,w,o.dir,11.4+.8*k),side0,[2.9,-3.2][k]),side0.rotated([.5,2.5][k]),{"sail":1.,"lantern":true,"red":k==1})
		h.own(b)
		calm.append(b)
		# Two in each: nobody left them empty out there.
		for j in 2:
			var who=c.actor([["guardian","villager"],["slinger","mender"]][k][j],k,b.p)
			c.board(who,b,[0,2][j])
			h.own(who)
	var glass=Glass.new()
	glass.begin(c)
	c.stage.add_child(glass)
	glass.boats=calm
	# Over the bend of the sea the drawn water lies a little lower than the counted one:
	# they sit deeper, or a bright gap shows under the keel.
	B.hands(c).tick(func(_dt):
		for b in calm:
			if !is_instance_valid(b.node):continue
			var deep:Vector3=c.w.up(b.p)*.17
			b.node.position-=deep
			if b.lamp:b.lamp.at-=deep)
	c.cam(B.horizon(c,B.go(c,w,side0,-1.2),1.5,o.dir.rotated(.10),{"sun":7.,"lift":1.,"fov":34.}),B.horizon(c,B.go(c,w,side0,.9),2.6,o.dir.rotated(-.05),{"sun":6.,"lift":-1.5,"fov":34.}),5.,"linear")
	await c.wait(5.)
	glass.free()
	# 2. Down out of the evening to the ring. One of them is on her knees.
	S.place(c,"amb_summit",.2)
	c.cam({"p":spot,"yaw":yaw+.55,"pitch":62,"d":21.,"h":.2,"fov":36},{"p":spot,"yaw":yaw+.05,"pitch":18,"d":11.,"h":.5},6.2,"soft")
	c.walk(hero,spot-over*.42,false,.46)
	await c.wait(3.6)
	c.say("sl_1")
	await c.wait(2.6)
	# 3. Between the two crowds, with the light behind them.
	c.look(rival,hero)
	c.pose(hero,"offer",.8)
	var back=c.open_yaw(spot,c.behind(B.sun_side(c)),9.,12.)
	var low={"p":spot,"yaw":back+.48,"pitch":6,"d":9.4,"h":.7,"fov":34,"side":.22}
	var grass=B.hands(c)
	B.foreground(c,"fern",-.9,{"shot":low,"dist":1.9,"angle":.50,"tall":.8,"hands":grass})
	B.foreground(c,"shrub",1.,{"shot":low,"dist":2.2,"angle":.52,"tall":.8,"hands":grass})
	c.focus(spot,0,.04)
	c.cam(low,{"yaw":back-.14,"pitch":11,"d":10.4,"side":-.05},7.4,"linear")
	await c.wait(1.)
	c.pose(rival,"stand",1.8)
	# They look up one after the other, not on a word of command.
	for i in theirs.size():later(c,theirs[i],"stand",.25+.5*((i*4)%7))
	await c.wait(1.3)
	c.pose(hero,"hold",.8)
	var lamp=c.give(hero,.6)
	c.pose(rival,"offer",1.2)
	c.glow(spot,.8,Color("ffb066"),.8,3.4)
	c.light("blue",10.)
	c.say("sl_2")
	await c.wait(3.6)
	c.release(hero,.8)
	c.music("m_end_any",.85,1.4)
	await c.wait(1.5)
	# 4. One light for everybody: a true count, red and blue. Up with them.
	var points=[]
	# From the ring itself, in the open lane between the two crowds.
	for across in [-3.2,-2.,2.,3.2]:
		for along in [-.7,.7]:
			var q=spot+side*across+over*along
			if c.w.altitude(q)>.1:points.append(q)
	if points.is_empty():points=[spot-side*2.,spot+side*2.]
	var half=maxi(6,fallen/2)
	# Seen from where open water and sky lie behind them: before the rock and the palms
	# every light seemed to fly through a crown. The air carries them out over that water.
	var free=open_air(c,spot,back-.7)
	var out_there=S.into(free)
	# All of them are in the air at the cut: none may grow out of the grass on camera.
	for red in [false,true]:
		var up=c.lanterns(half,{"points":points,"over":3.,"size":.56,"red":red,"wind":out_there*.24})
		if up:up.born=c.t-3.2
	var up_there=ours+theirs+[hero,rival]
	for i in up_there.size():later(c,up_there[i],"look_up",.17*((i*7)%13))
	join(c,ours,theirs,spot,over,side)
	c.focus(null,0,.02)
	# Low, and up with them: a few heads over the people they are in the open sky.
	var from4={"p":spot,"yaw":free-.24,"pitch":8,"d":16.5,"h":1.5,"fov":36,"side":.46}
	var to4={"p":spot,"yaw":free+.2,"pitch":11,"d":20.,"h":4.6,"side":.30}
	# The few trees on the far shore too: from here the lamps seemed to fly through them.
	preload("res://scenes/finale.gd").open_air(c,from4,to4,6.6,[],true)
	c.cam(from4,to4,6.6,"linear")
	await c.wait(6.6)
	# 5. And then the first wave. (Not c.sound("tide"): under that name lies a spoken
	# lesson of the tutorial, and it talked into her words.)
	c.sound("tide1",null,1.3)
	S.place(c,"amb_shore_night",.45)
	# The music makes room: this shot and her question are about what they hear.
	c.song_goal=.5
	swell(c,3.5,1.4)
	# Shallow water and sand are far brighter than the ring: the evening goes on.
	c.light("blue",0,{"night":.68,"sunset":.62,"exposure":.80})
	await B.surf(c,{"near":spot,"light":"","secs":4.4,"birds":1,"wreck":false,"flip":true})
	# 6. The same two boats, and wind in both sails. She has heard it too.
	S.place(c,"amb_shore_night",.6)
	c.light("blue",0,{"night":.62,"sunset":.62,"exposure":1.02})
	c.light("blue",12.,{"night":.78,"sunset":.45,"exposure":1.04})
	var out:Vector2=o.dir
	var pair=[]
	for k in 2:
		var b=c.boat(B.go(c,B.go(c,w,out,10.4+1.5*k),side0,[1.9,-2.2][k]),out.rotated(.16),{"sail":1.,"lantern":true,"red":k==1})
		# On her course from the first frame: no turn on the spot after the cut.
		var to=B.go(c,b.p,out.rotated(.16),11.)
		b.heading=-(to-b.p).angle()
		for j in 2:
			var who=c.actor([["guardian","villager"],["slinger","mender"]][k][j],k,b.p)
			c.board(who,b,[0,2][j])
		c.sail(b,to,26.,"linear")
		pair.append(b)
	for red in [false,true]:
		var up=c.lanterns(half,{"p":B.go(c,w,out,15.),"r":9.,"from":"sea","over":8.4,"size":.6,"red":red,"wind":out*.2})
		if up:up.born=c.t-9.
	if B.dark(c):B.moon(c,B.hands(c),w,2.,out.rotated(.10),13.,1.1)
	c.focus(null,0,.02)
	c.cam(B.horizon(c,B.go(c,w,side0,.9),.8,out.rotated(.05),{"far":10.,"lift":3.,"fov":35.,"side":.10}),B.horizon(c,B.go(c,B.go(c,w,side0,-.8),out,-1.4),4.6,out.rotated(-.04),{"far":13.,"lift":4.,"fov":37.,"side":.26}),10.,"linear")
	# The second wave has just run out when she asks, and a third one answers her.
	await c.wait(1.2)
	c.say("sl_3")
	c.card("Nobody on either side has to stand in that ring again.",[])
	swell(c,2.3,1.)
	await c.wait(3.2)
	c.song_goal=.85
	await c.wait(2.7)

static func swell(c,late:float,gain:float):
	await c.wait(late)
	if !c.dead:c.sound("tide1",null,gain)

# From which side the picture behind the ring is water and sky, not rock and crowns.
static func open_air(c,spot:Vector2,want:float)->float:
	var best=INF
	var out=want
	var floor0:float=c.w.altitude(spot)
	for k in 24:
		var yaw=want+k*TAU/24.
		var cost=.35*absf(wrapf(yaw-want,-PI,PI))
		for turn in [-.42,-.21,.0,.21,.42]:
			var d=3.
			while d<27.:
				var q=B.go(c,spot,S.into(yaw+turn),d)
				var h:float=c.w.altitude(q)
				if h>-.05:cost+=.05+.30*maxf(.0,h-floor0-.2)
				if d>11.:
					for o in c.props_near(q,1.6):
						if !o.small:cost+=.16
				d+=2.
			# And nothing high between the lens and the ring.
			for e in [6.,10.,14.,18.]:cost+=.5*maxf(.0,c.w.altitude(B.go(c,spot,-S.into(yaw+turn*.5),e))-floor0-.25*e*.5)
		if cost<best:
			best=cost
			out=yaw
	print("SCENE lanterns seen from ",snappedf(out-want,.01)," cost ",snappedf(best,.01))
	return out

static func later(c,who,kind:String,late:float):
	await c.wait(late)
	if !c.dead and is_instance_valid(who.node):c.pose(who,kind,1.2)

# The sea stands still. In a scene its clock runs on, with every ripple of a windy day, and
# this low over the water the ripples crawled and the mirrored hulls broke into trembling
# crumbs. Here time in the water almost stops and only its long, soft shapes are left, so sky,
# sun and boats lie in it whole. The cut, a skip or the end of the scene gives the sea back.
class Glass extends Node:
	const SLOW=.10
	var c
	var sea:ShaderMaterial
	var kept={}
	var from=.0
	var t0=.0
	var held=.0
	var boats=[]
	func begin(c0):
		c=c0
		sea=c.w.sea_mat
		t0=c.t
		from=c.w.phase+c.t
		process_mode=Node.PROCESS_MODE_ALWAYS
		# After cinema.gd has set the clock of this frame.
		process_priority=1000
		if DisplayServer.get_name()=="headless":return
		for row in [["map_ocean",16],["currents",32]]:
			var was=sea.get_shader_parameter(row[0])
			var soft=still(was,row[1])
			if soft==null:continue
			kept[row[0]]=was
			sea.set_shader_parameter(row[0],soft)
	static func still(map,n:int):
		if !(map is Texture2D):return null
		var im:Image=map.get_image()
		if im==null or im.is_compressed() and im.decompress()!=OK:return null
		im.clear_mipmaps()
		im.convert(Image.FORMAT_RGBA8)
		# Halved step by step, so nothing of the small ripples stays behind as noise.
		while im.get_width()>n:im.resize(maxi(n,im.get_width()/2),maxi(n,im.get_height()/2),Image.INTERPOLATE_BILINEAR)
		im.resize(256,256,Image.INTERPOLATE_CUBIC)
		im.generate_mipmaps()
		return ImageTexture.create_from_image(im)
	func now()->float:return from+(c.t-t0)*SLOW
	func _process(_dt):
		if !sea or !c.on_stage():return
		sea.set_shader_parameter("clock",now())
		# The swell itself stands almost still too, for the sea and the hulls alike: with the
		# hulls alone at rest the water sank away under them and they hung in the air.
		var late=(c.t-t0)*(1.-SLOW)
		c.g.water.lag+=late-held
		held=late
		for b in boats:b.list0=-c.t*1.1
	func _exit_tree():
		c.g.water.lag=maxf(.0,c.g.water.lag-held)
		for key in kept:sea.set_shader_parameter(key,kept[key])
		kept={}
