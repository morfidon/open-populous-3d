extends "res://spells/b_look.gd"
# The grass lies down in a spiral, the light dims inside it, and each
# captive keeps small moths of violet light about the head.
const MOTH=preload("res://spells/b_moth.gdshader")
var moths
var soil
var glow
func tail():return 26.
func build():
	total=60.
	soil=own(s.ground(z.p,6,3.3))
	var parts=[]
	var veil=[]
	for i in 80:
		var a=i*.42
		var d=3.2*(1.-i/90.)
		var q=z.p+Vector2.from_angle(a)*d
		var v=(Vector2.from_angle(a+PI*.62))*r(1.1,1.9)
		parts.append(s.spark(s.at(q,.10+r(.0,.15)),Vector3(v.x,r(.05,.4),v.y),r(.012,.020),i*.007+r(.0,.1),r(.9,1.7),Color(.50,.22,1.,.85),1.5,.0,.7,1.3,.2))
	for i in 8:
		var a=i*TAU/8.
		var d=Vector2.from_angle(a)
		var v=Vector2.from_angle(a+PI*.6)*2.1
		veil.append(s.puff(s.at(z.p+d*2.4,.12),Vector3(v.x,.08,v.y),.5,r(1.5,2.1),r(.0,.3),r(1.1,1.9),Color(.16,.08,.30,s.tune("veil",.22)),.35,1.3,.06))
	own(s.cards(z.p,parts,s.SPARK,null,8.))
	own(s.cards(z.p,veil,s.SMOKE,null,8.)).material_override.set_shader_parameter("soft",.8)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=s.quad
	mm.instance_count=21
	for i in 21:mm.set_instance_transform(i,Transform3D.IDENTITY)
	moths=MultiMeshInstance3D.new()
	moths.multimesh=mm
	moths.material_override=s.material(MOTH)
	own(s.holder(moths,z.p,60.))
	glow=own(s.lamp(z.p,.9,Color("8a5cff"),4.6),false)
func play(t):
	var u=g.by_id(z.owner) if z.has("owner") else null
	var left=(z.life-z.age)*.025
	var show0=u!=null and !ended and u.hp>.0 and g.visible_at(u.p)
	moths.visible=show0
	if show0:
		var m=moths.material_override
		m.set_shader_parameter("centre",w.spot(u.p,.92))
		m.set_shader_parameter("up",w.up(u.p))
		m.set_shader_parameter("gain",smoothstep(.2,.8,t)*smoothstep(.0,2.2,left))
	glow.light_energy=g.fx.test_gain*3.4*smoothstep(.0,.2,t)*exp(-maxf(.0,t-.35)*2.4)
	soil.material_override.set_shader_parameter("gain",s.tune("soil",1.)*(1.-smoothstep(15.,24.,t)))
