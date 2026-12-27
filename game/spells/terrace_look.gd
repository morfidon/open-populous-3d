extends "res://spells/b_look.gd"
# A line of dust draws the plan, the earth is pressed flat and the rim
# is cut. Clods roll, dust settles, grass takes the soil back.
var soil
func tail():return 40.
func build():
	total=46.
	soil=own(s.ground(z.p,2,z.r*1.18))
	var dust=[]
	var clods=[]
	for i in 44:
		var a=i*TAU/44.+r(-.05,.05)
		var d=Vector2.from_angle(a)
		dust.append(s.puff(s.at(z.p+d*z.r*r(.94,1.04),.1),Vector3(d.x*r(.4,1.5),r(.5,1.7),d.y*r(.4,1.5)),r(.25,.4),r(1.1,1.8),i/44.*.28+r(.0,.35),r(1.3,2.4),Color(.30,.235,.15,.42),r(.4,.75),1.8,.12))
	for i in 20:
		var d=Vector2.from_angle(i*2.4)
		dust.append(s.puff(s.at(z.p+d*r(.3,1.2),.08),Vector3(d.x*r(3.,5.),r(.1,.5),d.y*r(3.,5.)),.3,r(1.1,1.7),.12+r(.0,.18),r(.9,1.6),Color(.32,.25,.16,.34),.6,1.7,.1))
	for i in 54:
		var d=Vector2.from_angle(i*2.39996+r(-.2,.2))
		var q=z.p+d*z.r*r(.80,.98)
		if w.altitude(q)<.1:continue
		var o=r(.5,2.1)
		clods.append(s.rock(s.at(q,.12),Vector3(d.x*o,r(1.8,4.2),d.y*o),r(.07,.22),.18+r(.0,.45),r(26.,70.),Color(.17,.105,.055) if i%4 else Color(.10,.125,.035)))
	var haze=own(s.cards(z.p,dust,s.SMOKE,null,10.))
	haze.material_override.set_shader_parameter("soft",.75)
	own(s.cards(z.p,clods,s.ROCK,s.stone,10.))
func play(t):
	soil.material_override.set_shader_parameter("gain",s.tune("soil",1.)*(1.-smoothstep(9.,total,t)))
