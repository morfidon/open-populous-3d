extends "res://spells/b_look.gd"
# The sea draws back, the broad wave of build 44 comes in and breaks in
# spray, runs uphill as foam and wood, then drains and leaves wet earth.
# tune "wall" brings back the free-standing wall, which was worse.
const WALL=preload("res://spells/b_wall.gdshader")
const WASH=preload("res://spells/b_wash.gdshader")
const SPEED=3.65
const WARN=.82
static var grid
static var floor0
var wall
var wave # the wave of build 44, drawn and moved by storm_art
var wash
var lamp0
var lanes=PackedFloat32Array()
var side:Vector2
var wood

func tail():return 72.

func build():
	total=95.
	side=Vector2(-z.dir.y,z.dir.x)
	lanes.resize(11)
	lanes.fill(1.)
	if !grid:
		grid=s.sheet(110,64)
		floor0=s.sheet(56,72)
		for m in [grid,floor0]:m.custom_aabb=AABB(-Vector3.ONE*60.,Vector3.ONE*120.)
	var mid=z.start+z.dir*(z.travel*.5)
	if s.tune("wall",.0)<.5:
		wave=g.rites.weather.create(z)
		for o in [wave.obj,wave.mark]:own(o,false)
	else:_wall(mid)
	wash=_piece(floor0,WASH,mid)
	wash.material_override.render_priority=-3
	wash.material_override.set_shader_parameter("rock_map",s.tex.b_rock)
	wash.material_override.set_shader_parameter("open_sea",.22 if wave else 1.)
	queued=[_spray.bind(mid),_drops.bind(mid),_wreckage.bind(mid)]

func _wall(mid):
	wall=_piece(grid,WALL,mid)
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	wall.material_override.set_shader_parameter("ripple",w.sea_mat.get_shader_parameter("currents"))
	wall.material_override.set_shader_parameter("life",z.life)
	wall.material_override.set_shader_parameter("tall",s.tune("wave",1.))
	wall.material_override.set_shader_parameter("froth",s.tune("froth",.0))
	wall.material_override.set_shader_parameter("hind",s.tune("hind",5.4))

func _piece(mesh,shader,mid):
	var o=MeshInstance3D.new()
	o.mesh=mesh
	var m=s.material(shader)
	o.material_override=m
	m.set_shader_parameter("field",w.tex)
	m.set_shader_parameter("foam_map",s.tex.b_foam)
	m.set_shader_parameter("start",z.start)
	m.set_shader_parameter("dir",z.dir)
	m.set_shader_parameter("breadth",z.r)
	m.set_shader_parameter("shore",z.shore)
	m.set_shader_parameter("travel",z.travel)
	m.set_shader_parameter("seed",fposmod(z.token*.618,1.))
	return own(s.holder(o,mid,24.))

func height(d)->float:
	var h=s.tune("wave",1.)*lerpf(1.35,2.15,smoothstep(-5.5,-.2,d-z.shore))
	return lerpf(h,.56*s.tune("wave",1.),smoothstep(.0,3.8,d-z.shore))

func _spray(mid):
	var white=Color(.47,.61,.70,.60)
	var parts=[]
	var run=z.travel/SPEED
	# Smoke blown off the crest for as long as the wall moves.
	for i in 40:
		var k=(i+r(.0,1.))/40.
		var t=.45+k*(run+.35)
		var d=maxf(.0,t-WARN)*SPEED
		var across=r(-.92,.92)*z.r
		var h=height(d)*(1.-smoothstep(.74,1.25,absf(across)/z.r))
		var q=z.start+side*across+z.dir*(d+h*.45-1.7*pow(across/z.r,2.))
		var on_land=smoothstep(z.shore-.5,z.shore+2.,d)
		parts.append(s.puff(s.at(q,h*r(.62,.98)),Vector3(z.dir.x*r(1.6,3.6),r(.6,2.),z.dir.y*r(1.6,3.6)),r(.3,.5),r(.8,1.4),t,r(.55,1.0),Color(white,lerpf(.52,.40,on_land)),r(.45,.8),1.6,-.5))
	# Boil where the foot bites, thick along the whole front.
	for i in 34:
		var k=(i+r(.0,1.))/34.
		var t=.7+k*run
		var d=maxf(.0,t-WARN)*SPEED
		var across=r(-.95,.95)*z.r
		var q=z.start+side*across+z.dir*(d+height(d)*.42+.5-1.7*pow(across/z.r,2.))
		parts.append(s.puff(s.at(q,r(.05,.4)),Vector3(z.dir.x*2.9,r(.3,1.1),z.dir.y*2.9),r(.3,.55),r(.8,1.3),t,r(.45,.85),Color(white,.62),r(.3,.6),1.,-.4))
	# The blow on the beach. Water goes straight up in a ragged fan.
	var hit=WARN+z.shore/SPEED
	for i in 26:
		var across=(i/25.*2.-1.)*z.r*.9+r(-.4,.4)
		var q=z.start+side*across+z.dir*(z.shore+1.2-1.7*pow(across/z.r,2.)+r(-.4,.6))
		var up0=r(2.6,5.6)*(1.-.5*pow(across/z.r,2.))
		parts.append(s.puff(s.at(q,r(.4,1.6)),Vector3(z.dir.x*r(.5,2.6),up0,z.dir.y*r(.5,2.6)),r(.35,.6),r(1.05,1.85),hit+r(-.05,.28)+absf(across)/z.r*.22,r(.75,1.3),Color(white,.50),r(.35,.75),2.1,-1.2))
	var foam=own(s.cards(mid,parts,s.SMOKE,null,24.))
	foam.material_override.set_shader_parameter("soft",s.tune("spray",.62))

func _drops(mid):
	var drops=[]
	var run=z.travel/SPEED
	var hit=WARN+z.shore/SPEED
	for i in 420:
		var late=i<220
		var t=hit+r(.0,.35) if late else r(.5,run+WARN)
		var d=z.shore+r(.4,1.4) if late else maxf(.0,t-WARN)*SPEED+1.4
		var across=r(-.95,.95)*z.r
		var q=z.start+side*across+z.dir*(d-1.7*pow(across/z.r,2.))
		var h=.8 if late else height(d)*(.75-.5*absf(across)/z.r)
		drops.append(s.spark(s.at(q,h),Vector3(z.dir.x*r(.5,5.),r(2.5,9.) if late else r(.5,3.2),z.dir.y*r(.5,5.))+Vector3(side.x,.0,side.y)*r(-1.4,1.4),r(.016,.034),t,r(.6,1.3),Color(.72,.90,.98,.75),1.1,9.8,.25,.24,.0))
	own(s.cards(mid,drops,s.SPARK,null,24.))

func _wreckage(mid):
	# Planks and branches ride the bore and stay where the water left them.
	var parts=[]
	var start0=WARN+z.shore/SPEED
	for i in 30:
		var goal=z.shore+r(.6,maxf(1.6,z.travel-z.shore+1.2))
		var across=r(-.85,.85)*z.r
		var from0=z.shore-.2
		var time=maxf(.35,(goal-from0)/SPEED)
		var a=z.start+side*across+z.dir*from0
		var b=z.start+side*(across+r(-.8,.8))+z.dir*goal
		if w.altitude(b)<.12 or w.altitude(b)>1.5:continue
		var ha=w.R*.0+maxf(.0,w.altitude(a))+.5
		var hb=maxf(.0,w.altitude(b))+.06
		var grav=5.
		var vy=(hb-ha+.5*grav*time*time)/time
		var v=Vector3((b.x-a.x)/time,vy,(b.y-a.y)/time)
		var tone=Color(.17,.105,.055) if i%3 else Color(.05,.075,.02)
		var row=[Vector3(a.x,ha,a.y),v,Vector3(r(.10,.19),time,r(-6.,6.)),Vector3(start0+r(-.1,.2),time+60.,grav),Color(tone.r,tone.g,tone.b,.0),Color(s.rng.randf(),.0,.0,.0)]
		parts.append(row)
	if parts.is_empty():return
	wood=own(s.cards(mid,parts,s.ROCK,s.stone,24.))
	wood.material_override.set_shader_parameter("stretch",Vector3(4.6,.55,.7))

func play(t):
	var front=minf(z.travel,maxf(.0,t-WARN)*SPEED)
	var dt=g.get_process_delta_time()
	for k in 11:lanes[k]=move_toward(lanes[k],.0 if int(z.blocked)&(1<<k) else 1.,dt*4.5)
	if wave and is_instance_valid(wave.obj):
		if ended:
			wave.obj.visible=false
			wave.mark.visible=false
		else:
			g.rites.weather.update(z,wave)
			if t>z.age+.06:
				# The match is over: only the picture runs on, and fades.
				wave.mark.visible=false
				for m in [wave.mat,wave.bits,wave.shade]:
					m.set_shader_parameter("phase_time",t)
					m.set_shader_parameter("left",maxf(.0,z.life-t))
					m.set_shader_parameter("density",g.rites.weather.density*(1.-smoothstep(.0,.86,t-z.age)))
	if wall:wall.visible=t<z.life
	if wall and wall.visible:
		var m=wall.material_override
		m.set_shader_parameter("front",front)
		m.set_shader_parameter("lanes",lanes)
		m.set_shader_parameter("night",g.climate.state.x)
		var star=w.sea_mat.get_shader_parameter("sunlight")
		if star is Vector3:m.set_shader_parameter("star",star)
	wash.material_override.set_shader_parameter("lanes",lanes)
	wash.material_override.set_shader_parameter("gain",1.-smoothstep(total-9.,total,t))
	dark=.16*smoothstep(.0,.7,t)*(1.-smoothstep(z.life-1.2,z.life+.6,t))
