extends "res://spells/b_look.gd"
# Steam and hopping stones, then the top goes: rock, fire and an ash
# column with lightning in it. Lava runs down, crusts and stays as rope.
const CONE=preload("res://spells/b_cone.gdshader")
const OPEN=1.65
const BEAT=1.34
static var skin
var cone
var smoke
var bolts=[]
var glow
var glow2
var blow=-9.
var late=.0
var crater:Vector3

func tail():return 170.

# 7,000 points in script take 8 ms, so the loading screen lays them out.
static func lay(stage):
	if skin:return
	skin=stage.sheet(150,46)
	skin.custom_aabb=AABB(-Vector3.ONE*60.,Vector3.ONE*120.)

func build():
	total=190.
	lay(s)
	own(s.ground(z.p,4,9.4))
	cone=MeshInstance3D.new()
	cone.mesh=skin
	var m=s.material(CONE)
	cone.material_override=m
	m.set_shader_parameter("field",w.tex)
	m.set_shader_parameter("foam_map",s.tex.b_foam)
	m.set_shader_parameter("rock_map",s.tex.b_rock)
	m.set_shader_parameter("anchor",z.p)
	m.set_shader_parameter("seed",fposmod(z.token*.618,1.))
	m.set_shader_parameter("now",.0)
	own(s.holder(cone,z.p,11.),false)
	cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	cone.visible=false
	queued=[_smoke,_fire,_stones]
	crater=w.spot(z.p,2.6)
	glow=own(s.lamp(z.p,4.2,Color("ff6a22"),11.),false)
	glow2=own(s.lamp(z.p,8.,Color("9db4ff"),13.),false)
	var up=w.up(z.p)
	for i in 4:
		var side=w.frame(z.p)*Vector3(r(-1.5,1.5),.0,r(-1.5,1.5))
		var b=s.bolt(z.p,crater+up*r(7.,10.)+side*1.6,crater+up*r(1.5,3.)-side*.6,.085,4)
		bolts.append([own(b,false),OPEN+[.55,1.75,2.9,4.4][i]])

func _smoke():
	var ash=[]
	var base=maxf(.0,w.altitude(z.p))
	for i in 12:
		var q=ring(z.p,r(.4,2.6))
		ash.append(s.puff(s.at(q,.05),Vector3(r(-.3,.3),r(1.6,3.2),r(-.3,.3)),.22,r(.9,1.5),r(.05,1.3),r(.8,1.4),Color(.55,.56,.56,.42),.7,1.4,.5))
	# The column. Young smoke is dense and lit from under, old smoke spreads.
	for i in 46:
		# The first blast throws a whole column at once, the rest feeds it.
		var first=i<16
		var k=.0 if first else (i-16)/29.
		var birth=OPEN+(.02+i*.016 if first else .30+k*6.4+r(.0,.14))
		var q=ring(z.p,r(.0,.6))
		var up0=(lerpf(1.4,8.6,i/15.) if first else lerpf(7.2,4.6,k))*r(.88,1.1)
		var out=Vector2.from_angle(r(.0,TAU))*r(.1,.9)
		var tone=Color(.050,.045,.044).lerp(Color(.125,.115,.110),r(.0,.55))
		ash.append(s.puff(Vector3(q.x,base+2.6+r(-.2,.5),q.y),Vector3(out.x,up0,out.y),r(1.1,1.6),r(3.7,5.4),birth,r(4.4,6.4),Color(tone,.94),r(.10,.38),.52,.55,r(.03,.09),r(-.10,.10)))
	for b in 3:
		# Ground-hugging surge at each blast.
		for i in 11:
			var a=i*TAU/11.+r(-.2,.2)
			var d=Vector2.from_angle(a)
			ash.append(s.puff(s.at(z.p+d*r(1.6,2.4),1.4),Vector3(d.x*r(3.,5.),r(-.6,.6),d.y*r(3.,5.)),r(.5,.8),r(1.7,2.6),OPEN+b*BEAT+r(.05,.2),r(1.2,2.1),Color(.095,.085,.078,.72),r(.4,.7),1.7,.12,.06))
	smoke=own(s.cards(z.p,ash,s.SMOKE,null,30.))
	smoke.material_override.set_shader_parameter("soft",s.tune("ash",.15))

func _fire():
	var fire=[]
	var base=maxf(.0,w.altitude(z.p))
	for b in 3:
		for i in 95:
			var d=Vector2.from_angle(r(.0,TAU))*r(.2,4.6)
			fire.append(s.spark(Vector3(z.p.x+d.x*.1,base+2.7,z.p.y+d.y*.1),Vector3(d.x,r(5.,13.),d.y),r(.025,.075),OPEN+b*BEAT+r(.0,.34),r(.8,2.1),Color(1.,.52,.13,.95),r(2.4,4.6),8.,.35,.9))
	# A fountain that never quite stops, and embers that ride the smoke.
	for i in 130:
		var d=Vector2.from_angle(r(.0,TAU))*r(.05,1.5)
		fire.append(s.spark(Vector3(z.p.x,base+2.5,z.p.y),Vector3(d.x,r(3.2,7.4),d.y),r(.02,.05),OPEN+.2+i*.052,r(.7,1.3),Color(1.,.55,.15,.9),3.2,8.,.3,.8))
	for i in 70:
		var q=ring(z.p,r(.5,4.6))
		fire.append(s.spark(Vector3(q.x,base+r(5.,10.),q.y),Vector3(r(-.3,.3),r(-1.3,-.5),r(-.3,.3)),r(.014,.028),OPEN+1.+r(.0,8.),r(2.5,5.),Color(1.,.42,.10,.8),1.5,.05,.05,.15))
	own(s.cards(z.p,fire,s.SPARK,null,26.))

func _stones():
	var stones=[]
	var base=maxf(.0,w.altitude(z.p))
	for b in 3:
		for i in 15:
			var d=Vector2.from_angle(r(.0,TAU))
			var v=Vector3(d.x*r(1.2,5.2),r(5.5,11.),d.y*r(1.2,5.2))
			stones.append(s.rock(Vector3(z.p.x+d.x*.4,base+2.9,z.p.y+d.y*.4),v,r(.14,.44),OPEN+b*BEAT+r(.0,.12),r(14.,40.),Color(.055,.048,.046),r(.10,.25),r(.7,1.2),8.4))
	# Rubble round the foot hides the seam and stays.
	for i in 46:
		var a=i*2.39996+r(-.2,.2)
		var q=z.p+Vector2.from_angle(a)*(4.25+r(-.7,1.1))
		if w.altitude(q)<.15:continue
		var from0=z.p+Vector2.from_angle(a)*2.2
		var v=Vector3((q.x-from0.x)/.7,r(2.,3.4),(q.y-from0.y)/.7)
		stones.append(s.rock(Vector3(from0.x,base+1.9,from0.y),v,r(.16,.52),OPEN+.25+r(.0,.5),185.,Color(.075,.066,.062),r(.0,.14),.7))
	var boulders=own(s.cards(z.p,stones,s.ROCK,s.stone,16.))
	boulders.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func pulse(_n,_p,_h):
	blow=g.elapsed-t0
	late=maxf(.0,blow-OPEN-_n*BEAT)

func play(t):
	var open=t-OPEN-late
	cone.visible=open>.0 and z.pulse>0 or t>9.
	var beat=exp(-maxf(.0,t-blow)*2.6)*smoothstep(.0,.05,t-blow)
	if cone.visible:
		cone.material_override.set_shader_parameter("now",maxf(.0,open))
		cone.material_override.set_shader_parameter("pulse",beat)
		cone.material_override.set_shader_parameter("gain",1.-smoothstep(total-10.,total,t))
	var alive=smoothstep(.0,.3,open)*(1.-smoothstep(6.5,12.,open))
	var flick=.86+.09*sin(t*11.)+.05*sin(t*23.7)
	glow.position=w.spot(z.p,2.2)
	glow.light_energy=g.fx.test_gain*(alive*(.62+1.7*beat)*flick+.9*smoothstep(.2,1.6,t)*(1.-smoothstep(1.6,2.2,t)))
	dark=.42*smoothstep(OPEN,OPEN+1.4,t)*(1.-smoothstep(8.,13.,t))
	cloudy=.55*smoothstep(OPEN,OPEN+2.,t)*(1.-smoothstep(8.,14.,t))
	if !smoke:return
	var m=smoke.material_override
	m.set_shader_parameter("lamp_a",Vector4(crater.x,crater.y,crater.z,1.5))
	m.set_shader_parameter("ink_a",Vector3(1.5,.36,.05)*alive*(.22+.75*beat)*flick)
	var flash=.0
	for b in bolts:
		var k=t-b[1]
		var f=exp(-maxf(.0,k)*11.)+.7*exp(-absf(k-.13)*26.) if k>.0 else .0
		b[0].visible=f>.02 and k<.6
		if b[0].visible:b[0].material_override.set_shader_parameter("flash",f)
		flash=maxf(flash,f if k<.6 else .0)
	var top=crater+w.up(z.p)*6.
	m.set_shader_parameter("lamp_b",Vector4(top.x,top.y,top.z,4.5))
	m.set_shader_parameter("ink_b",Vector3(.95,1.05,1.45)*flash*.75)
	glow2.light_energy=1.3*flash
	m.set_shader_parameter("wind",Vector2(.55,.22))
