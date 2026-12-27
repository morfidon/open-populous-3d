extends "res://spells/b_look.gd"
# One drop falls, a clear ring of water runs out, colour and flowers
# come back behind it under a short sunlit rain.
const RAIN=preload("res://spells/b_rain.gdshader")
const BOW=preload("res://spells/b_bow.gdshader")
var rain
var soil
var bow
var lamp0
func tail():return 24.
func build():
	total=36.
	soil=own(s.ground(z.p,3,z.r*1.12))
	lamp0=own(s.lamp(z.p,1.6,Color("9dffdc"),8.),false)
	var parts=[]
	var drops=[]
	for i in 14:
		var d=Vector2.from_angle(i*TAU/14.+r(-.1,.1))
		parts.append(s.puff(s.at(z.p+d*.3,.08),Vector3(d.x*r(3.6,6.4),r(.8,2.6),d.y*r(3.6,6.4)),.25,r(.8,1.35),r(.0,.09),r(.5,.9),Color(.46,.68,.72,.38),.6,1.9,-.5))
	for i in 9:
		var d=Vector2.from_angle(r(.0,TAU))
		parts.append(s.puff(s.at(z.p,.1),Vector3(d.x*.5,r(3.2,6.),d.y*.5),.2,r(.6,1.),r(.0,.06),r(.7,1.2),Color(.62,.72,.74,.62),.5,1.9,-1.6))
	for i in 150:
		var d=Vector2.from_angle(r(.0,TAU))
		var v=r(1.4,6.)
		drops.append(s.spark(s.at(z.p+d*.15,.12),Vector3(d.x*v,r(1.5,6.4),d.y*v),r(.014,.028),r(.0,.1),r(.6,1.2),Color(.62,.95,.93,.8),1.35,9.8,.2,.3,.0))
	for i in 80:
		var q=ring(z.p,z.r*sqrt(r(.02,.9)))
		drops.append(s.spark(s.at(q,r(.1,.4)),Vector3(r(-.2,.2),r(.35,.9),r(-.2,.2)),r(.022,.040),.4+r(.0,5.5),r(1.4,2.6),Color(.72,1.,.55,.8),1.3,.0,.3,.1,.0))
	var spray=own(s.cards(z.p,parts,s.SMOKE,null,12.))
	spray.material_override.set_shader_parameter("soft",.85)
	own(s.cards(z.p,drops,s.SPARK,null,12.))
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=s.quad
	mm.instance_count=230
	for i in mm.instance_count:mm.set_instance_transform(i,Transform3D.IDENTITY)
	rain=MultiMeshInstance3D.new()
	rain.multimesh=mm
	var m=s.material(RAIN)
	m.set_shader_parameter("field",w.tex)
	m.set_shader_parameter("anchor",z.p)
	m.set_shader_parameter("reach",z.r)
	m.set_shader_parameter("top",4.4)
	m.set_shader_parameter("slant",Vector2(.05,.02))
	m.set_shader_parameter("tint",Vector3(.95,1.08,1.1))
	rain.material_override=m
	own(s.holder(rain,z.p,12.))
	bow=MeshInstance3D.new()
	bow.mesh=s.quad
	bow.material_override=s.material(BOW)
	own(s.placed(bow,z.p,14.),false)
func play(t):
	lamp0.light_energy=g.fx.test_gain*(3.2*smoothstep(.0,.12,t)*exp(-t*1.5)+.5*smoothstep(.3,1.2,t)*(1.-smoothstep(5.5,8.,t)))
	rain.visible=t<3.6
	rain.material_override.set_shader_parameter("gain",smoothstep(.15,.6,t)*(1.-smoothstep(1.9,3.5,t))*.95)
	var k=smoothstep(.7,1.5,t)*(1.-smoothstep(2.8,4.6,t))*(1.-g.climate.state.x)
	bow.visible=k>.004
	if bow.visible:
		var up=w.up(z.p)
		var eye=(g.cam.position-w.spot(z.p)).normalized()
		var side=up.cross(eye).normalized()
		bow.global_transform=Transform3D(Basis(side*9.4,up*8.4,side.cross(up)),w.spot(z.p,.1)-eye.slide(up).normalized()*2.6)
		bow.material_override.set_shader_parameter("gain",k)
	soil.material_override.set_shader_parameter("gain",s.tune("soil",1.)*(1.-smoothstep(total-16.,total,t)))
