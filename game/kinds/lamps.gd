extends "res://kinds/base.gd"

# Two paper lanterns stand at the fire. Each click lets one go. Then nothing
# happens for a while, and that is the point: no marker, no hint, no music.
const PATIENCE=20
const RISE=26.
const KNEE=.9
# How far from the fire they may stand, and the second look between the first.
const RINGS=[[1.9,0.],[2.4,0.],[2.9,0.],[3.4,0.],[3.9,0.],[4.4,0.],[5.2,0.],[6.,0.],[2.1,.5],[2.65,.5],[3.15,.5],[3.65,.5],[4.15,.5],[4.8,.5]]
const Clear=preload("res://clear_sky.gd")
var paper=[]
var lights=[]

func enter():
	s().timer=0
	s().aux.erase("wait_at")

# The first mission keeps its own places and its own wind.
func valley():return v.index==9

# The ground round the fire: [place, room beside it, what speaks against it,
# how badly the climb is crossed in the usual view, missing air]. Looks further out only
# where nothing near the fire is good.
func _places(fire,air):
	var out=[]
	var seen=Clear.views(g,air,fire)
	var free=0
	var posts=w.occupied.filter(func(b):return b[0].distance_to(fire)<14.)
	for pair in RINGS:
		if pair[0]>4.6 and free>=6 or pair[1]>0. and free>=4:break
		var reach=pair[0]
		for i in 24:
			var q=fire+Vector2.from_angle(TAU*(i+pair[1])/24.)*reach
			if !w.passable(q) or w.altitude(q)<.2:continue
			# Open ground in front, so nothing stands between them and the eye.
			var hidden=0.
			var room=2.
			for b in posts:
				var ahead=b[0]-q
				if ahead.y>0. and ahead.y<6. and absf(ahead.x)<b[1]+.7:hidden=1.
				room=minf(room,ahead.length()-b[1])
			if room<.25:continue
			if q.distance_to(g.BASE)<4.2:hidden+=.6
			var foot=w.altitude(q)
			# It goes straight up from here: no crown, eave or tower over it.
			var short=maxf(.0,Clear.need(1.28)-Clear.room(w,air,q,foot+.4))
			hidden+=4.*short+reach*.073+absf(foot-w.altitude(fire))*.33
			# And none before or behind it in the picture, least of all a tower
			# with a fire of its own.
			var crossed=4 if short>0. else Clear.crossed(seen,climb_path(q,Clear.hold(w,air,q,foot+.5),0. if valley() else 1.),1.28)
			if crossed==0 and short<=0. and room>=.4:free+=1
			out.append([q,room,hidden,crossed,short])
	return out

# Where a lantern let go at q is on its foot, when it leans away and at the end.
func climb_path(q,straight,side):
	var out=[]
	for up in [0.,straight,maxf(straight,RISE*.72)]:
		var free=maxf(0.,up-straight)
		var p=q+Vector2(.32*side,-.10)*free*.42
		out.append(w.up(p)*(w.R+w.altitude(q)+.52+up))
	return out

func spots():
	# Beside the fire that was just lit, toward the sea and the camera.
	if s().marks.is_empty():
		var fire=v.fire_near(site())
		if fire==null:fire=site()+Vector2(1,-2.5)
		var taken=[]
		var air=Clear.columns(g,fire,18.)
		var places=_places(fire,air)
		for j in int(task().n):
			var best=fire
			var score=-INF
			for row in places:
				var q=row[0]
				var room=row[1]
				var hidden=row[2]
				for o in taken:room=minf(room,o.distance_to(q)-1.15)
				for o in taken:hidden+=.12*maxf(0.,o.distance_to(q)-2.4)
				# A place with nothing before or behind the climb wins over every
				# other one, as long as a lantern has room to stand there.
				var value=minf(room,.8)*3.-hidden*3.-20.*row[3]-(200. if row[4]>0. or room<.25 else 0.)
				if value>score:
					score=value
					best=q
			taken.append(best)
			s().marks.append({"id":"lamp"+str(j),"p":best,"at":0,"done":0})
	return s().marks

func released():
	var n=0
	for m in s().marks:n+=int(m.done>0)
	return n

func let_go(m):
	if m.done>0:return
	m.done=s().clock
	s().timer=s().clock
	g.mixbus.spot("tv_paper%d"%(1+released()%3),m.p,.8,.2,811+released())
	v.tale.event("up%d"%released())
	if released()==int(task().n):v.trace(["the wait begins"])

func step():
	var row=spots()
	if s().timer==0:s().timer=s().clock
	if released()<int(task().n):
		if s().clock-s().timer>=PATIENCE*HZ:
			for m in row:
				if m.done==0:
					let_go(m)
					break
	else:
		var t=s().clock-s().timer
		if t%HZ==0:v.tale.event("wait+%d"%(t/HZ))

func waiting():return released()>=int(task().n)
func done():return waiting() and s().clock-s().timer>=int(task().get("wait",0))*HZ
func leave():s().marks.clear()

func target():
	for m in s().marks:
		if m.done==0:return m.p
	return site()

func headline():return "Wait." if waiting() else ""
func progress():return "" if waiting() else "%d / %d let go"%[released(),task().n]
func ratio():return float(released())/float(task().n)*.6+(.4*clampf(float(s().clock-s().timer)/maxf(1.,task().get("wait",1)*HZ),0.,1.) if waiting() else .0)
func silent():return waiting()
func calls():return s().marks.filter(func(m):return m.done==0).map(func(m):return {"p":m.p,"h":1.5})

func click(screen,_p):
	var best=null
	var d=46.
	for m in s().marks:
		if m.done>0 or !g.visible_at(m.p):continue
		for h in [.3,.8]:
			var gap=g.position2(m.p,h).distance_to(screen)
			if gap<d:
				d=gap
				best=m
	if best==null:return false
	let_go(best)
	return true

func wake():
	if valley() and DisplayServer.get_name()!="headless" and !g.get_tree().process_frame.is_connected(_panels):
		g.get_tree().process_frame.connect(_panels)
	for i in int(task().n):
		var shell=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=preload("res://sky_lanterns.gd").geometry()
		mm.instance_count=1
		shell.multimesh=mm
		shell.name="StoryLantern"
		shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.custom_aabb=AABB(-Vector3.ONE*(w.R+30.),Vector3.ONE*(w.R+30.)*2.)
		g.board.add_child(shell)
		var lamp=OmniLight3D.new()
		lamp.light_color=Color("ffae50")
		lamp.omni_range=3.4
		lamp.omni_attenuation=1.1
		lamp.shadow_enabled=false
		g.board.add_child(lamp)
		nodes.append(shell)
		nodes.append(lamp)
		paper.append(mm)
		lights.append(lamp)

# The view opens slowly behind the lanterns, as long as nobody takes the
# camera. The first scroll or move of the player ends it for good.
var gaze=-1.
var gaze_from=0.
var gaze_at=Vector2.ZERO
func _look_up(dt):
	if !waiting() or gaze==INF:return
	if gaze<0.:
		if g.distance>42. or g.position2(site(),.5).x<0.:
			gaze=INF
			return
		gaze_from=g.zoom
		gaze_at=g.focus
		gaze=0.
	elif absf(g.zoom-_gaze_zoom())>.01 or g.focus.distance_to(gaze_at)>.6:
		gaze=INF
		return
	gaze=minf(1.,gaze+dt/12.)
	g.zoom=_gaze_zoom()

func _gaze_zoom():return gaze_from+minf(13.,maxf(0.,33.-gaze_from))*smoothstep(0.,1.,maxf(0.,gaze))

# Away from the nearest tower, whichever side of the fire it stands on.
var lean=[]
func _lean(i):
	if !valley():return 1.
	while lean.size()<=i:
		var q=s().marks[lean.size()].p
		var push=0.
		for t in g.climate.towers:
			var d=q-t.p
			if absf(d.x)<12. and absf(d.y)<15.:push+=signf(d.x)/maxf(1.,absf(d.x))
		# And a little apart from each other, so that one can count them.
		var side=0.
		for m in s().marks:side+=signf(q.x-m.p.x)
		lean.append(clampf(push*2.4,-1.,1.)+.8*signf(side))
	return lean[i]

# While there is nothing to do but look up, the panels step back. They return
# with the first touch of mouse or key, in a pause and at the end. This runs
# on every frame of the window, because a paused game draws no beat.
var hush=1.
var touched=0
var rested=Vector2(-1,-1)
func _panels():
	if v==null or !is_instance_valid(g) or !is_instance_valid(g.hud):return
	var dt=minf(.1,g.get_process_delta_time())
	var now=Time.get_ticks_msec()
	if rested.distance_to(g.cursor)>3. or Input.is_anything_pressed():
		touched=now
		rested=g.cursor
	var quiet=g.state=="play" and waiting() and !v.state.end and !v.tale.talking() and now-touched>900
	hush=move_toward(hush,.25 if quiet else 1.,dt*(.5 if quiet else 3.))
	if g.hud.modulate.a!=hush:g.hud.modulate.a=hush

func _notification(what):
	if what==NOTIFICATION_PREDELETE and is_instance_valid(g) and is_instance_valid(g.hud):g.hud.modulate.a=1.

func close():
	if g.get_tree().process_frame.is_connected(_panels):g.get_tree().process_frame.disconnect(_panels)
	if is_instance_valid(g.hud):g.hud.modulate.a=1.
	super.close()

# How far each climbs before it leans away. Worked out as it goes, never saved.
var rises={}
func _rise(i):
	if !rises.has(i):
		var p=s().marks[i].p
		rises[i]=Clear.hold(w,Clear.columns(g,p),p,maxf(.0,w.altitude(p))+.5)
	return rises[i]

func _drift(i,up,climb)->Vector2:
	var free=maxf(.0,climb-_rise(i))
	return Vector2(.32*_lean(i),-.10)*free*.42+Vector2(sin(up*.7+i*2.),cos(up*.5+i))*.08*minf(1.,up)

func render(dt):
	if s().marks.size()<paper.size():return
	_look_up(dt)
	var now=s().clock*.025+minf(.025,g.step_bank)
	for i in paper.size():
		var m=s().marks[i]
		var up=now-m.done*.025 if m.done>0 else 0.
		var climb=maxf(.0,up-KNEE*(1.-exp(-up/KNEE)))*1.02
		var p=m.p+(_drift(i,up,climb) if up>.0 else Vector2.ZERO)
		var h=maxf(.0,w.altitude(m.p))+.52+climb+.03*sin(now*2.1+i*1.7)
		var basis=w.frame(p)
		basis=basis.rotated(basis.y,i*1.3+.12*sin(now*.6+i)).scaled(Vector3.ONE*1.28)
		var fade=1.-smoothstep(RISE*.72,RISE,up)
		var heat=.92+.06*sin(now*7.+i*3.)+.03*sin(now*12.7+i)
		paper[i].set_instance_transform(0,Transform3D(basis,w.up(p)*(w.R+h)))
		paper[i].set_instance_custom_data(0,Color(now+i*2.,.72+.16*i,fade,heat))
		lights[i].position=w.up(p)*(w.R+h+.1)
		lights[i].light_energy=1.5*heat*fade*(1.-smoothstep(3.,9.,climb))
