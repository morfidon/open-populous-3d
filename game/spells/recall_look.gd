extends "res://spells/b_look.gd"
# Every traveller becomes a small flame. They rise, cross the sky in a
# line and settle by the hearth, where they burn a while like lamps.
const HOME=preload("res://spells/b_home.gdshader")
var field0
var hearth
var soil
func tail():return 22.
func build():
	total=24.
	loose=true
	soil=own(s.ground(z.p,8,3.9))
	var rows=[]
	var motes=[]
	var n=0
	for id in z.get("ids",[]):
		var u=g.by_id(id)
		if !u:continue
		var goal=u.home_goal if u.get("home_goal")!=null else g.BASE
		var a=w.spot(u.p,.45)
		var b=w.spot(goal,.62)
		var far=a.distance_to(b)
		var start0=.34+n*.045
		for j in 16:
			rows.append([a,b,Vector3(.13,s.rng.randf(),clampf(far*.17,2.2,9.)),Vector3(start0,1.15+far*.006,9.),Color.WHITE,Color(j/16.,.0,.0,.0)])
		for j in 9:
			motes.append(s.spark(s.at(u.p+Vector2.from_angle(r(.0,TAU))*r(.05,.3),r(.0,.5)),Vector3(r(-.15,.15),r(1.2,3.2),r(-.15,.15)),r(.018,.034),start0-.3+r(.0,.35),r(.6,1.2),Color(1.,.68,.25,.95),2.4,.0,.5,.7,.3))
		n+=1
	if !rows.is_empty():
		var o=own(s.cards(z.p,rows,HOME,null,120.))
		o.material_override.render_priority=2
		own(s.cards(z.p,motes,s.SPARK,null,8.))
	field0=own(s.lamp(z.p,1.2,Color("ffb45a"),6.5),false)
	hearth=own(s.lamp(g.BASE,1.4,Color("ffb45a"),6.5),false)
func play(t):
	field0.light_energy=g.fx.test_gain*3.6*smoothstep(.0,.3,t)*exp(-maxf(.0,t-.5)*2.2)
	hearth.light_energy=g.fx.test_gain*2.4*smoothstep(1.1,1.7,t)*(1.-smoothstep(7.,10.5,t))
	soil.material_override.set_shader_parameter("gain",smoothstep(.0,.4,t)*(1.-smoothstep(12.,22.,t)))
