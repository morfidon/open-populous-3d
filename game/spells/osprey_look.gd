extends "res://spells/b_look.gd"
# The bird keeps its flight path. This adds what a big raptor does to
# the place: dust and feathers on every strike.
var seen=0
var count=0
func tail():return 30.
func build():
	total=70.
func play(t):
	if int(z.get("hits",0))>seen:
		seen=z.hits
		_strike(t,z.dest,Vector2(sin(z.yaw),cos(z.yaw)))
func _strike(t,p,dir):
	var dust=[]
	var bits=[]
	for i in 16:
		var d=(dir*r(.4,1.6)+Vector2.from_angle(r(.0,TAU))*r(.3,1.)).normalized()
		dust.append(s.puff(s.at(p,.08),Vector3(d.x*r(1.6,4.),r(.4,2.2),d.y*r(1.6,4.)),.22,r(.9,1.5),t+r(.0,.06),r(.8,1.6),Color(.27,.20,.125,.60),r(.45,.75),2.2,.25))
	for i in 11:
		var d=Vector2.from_angle(r(.0,TAU))*r(.4,1.8)
		bits.append(s.rock(s.at(p,r(.5,1.1)),Vector3(d.x,r(.6,2.),d.y),r(.13,.22),t,r(9.,24.),Color(.72,.62,.48) if i%3 else Color(.14,.09,.06),.0,.0,1.7))
	var puffs=own(s.cards(p,dust,s.SMOKE,null,6.))
	puffs.material_override.set_shader_parameter("soft",.8)
	var o=own(s.cards(p,bits,s.ROCK,s.stone,6.))
	o.material_override.set_shader_parameter("stretch",Vector3(1.8,.10,.42))
