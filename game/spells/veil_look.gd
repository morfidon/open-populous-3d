extends "res://spells/b_look.gd"
# Cold mist folds in from the rim and lies as a bank with a clear edge.
var mist
var soil
func tail():return 40.
func build():
	total=60.
	var parts=[]
	for i in 78:
		var rim=i<40
		var a=i*2.39996+r(-.2,.2)
		var d=(z.r*r(.68,.86)) if rim else z.r*sqrt(r(.0,.62))
		var q=z.p+Vector2.from_angle(a)*(d+(1.6 if rim else 1.1))
		var inward=-Vector2.from_angle(a+.5)
		var birth=(.0 if rim else .28)+r(.0,.55)
		parts.append(s.puff(s.at(q,(r(.28,.62) if rim else r(.15,.42))),Vector3(inward.x*r(.9,1.5),.0,inward.y*r(.9,1.5)),r(1.3,1.9),r(2.4,3.2) if rim else r(3.4,4.6),birth,maxf(3.,z.life-birth+r(-.6,1.4)),Color(.52,.60,.68,.50 if rim else .30),r(.0,.10),.95,.025,.0,r(-.05,.05)))
	mist=own(s.cards(z.p,parts,s.SMOKE,null,12.))
	mist.material_override.set_shader_parameter("pivot",z.p)
	mist.material_override.set_shader_parameter("whirl",.055)
	mist.material_override.set_shader_parameter("soft",1.)
	soil=own(s.ground(z.p,1,z.r*1.1))
func play(t):
	mist.material_override.set_shader_parameter("gain",1.-smoothstep(z.life-.4,z.life+1.6,t))
	mist.visible=t<z.life+1.7
	soil.material_override.set_shader_parameter("gain",smoothstep(.1,1.3,t)*(1.-smoothstep(total-14.,total,t)))
