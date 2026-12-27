extends "res://spells/b_look.gd"
# A shadow gathers, a person of pale light stands up out of it, and copies
# of that person keep walking out of the body and thinning, as sound does.
# The lure leaves as falling leaves of gold.
const GHOST=preload("res://spells/b_ghost.gdshader")
const BEAT=2.1
var glow
var soil
var skin
var twins=[]
var gone=false
var gone_at=99.
func tail():return 3.4
func build():
	total=20.
	soil=own(s.ground(z.p,7,1.9))
	var parts=[]
	var mist=[]
	for i in 90:
		var a=r(.0,TAU)
		var q=z.p+Vector2.from_angle(a)*r(.12,.42)
		var h=i/90.*1.05
		parts.append(s.spark(s.at(q,h),Vector3(cos(a+1.4)*.7,r(.2,1.1),sin(a+1.4)*.7),r(.012,.022),.05+h*.45+r(.0,.12),r(.6,1.3),Color(1.,.74,.32,.8),1.8,.0,1.2,.16,.2))
	for i in 18:
		var d=Vector2.from_angle(i*TAU/18.)
		mist.append(s.puff(s.at(z.p+d*1.7,.05),Vector3(-d.x*2.7,.04,-d.y*2.7),.3,.65,r(.0,.14),r(.6,.9),Color(.34,.27,.17,.30),.6,1.7,.03))
	own(s.cards(z.p,parts,s.SPARK,null,4.))
	own(s.cards(z.p,mist,s.SMOKE,null,4.))
	glow=own(s.lamp(z.p,.9,Color("ffd58a"),4.6),false)
	queued=[_double]
func _double():
	var u=g.by_id(z.unit)
	if !u or !is_instance_valid(u.get("model")):return
	var tint=Vector3(1.,.42,.24) if z.side==1 else Vector3(1.,.80,.40)
	skin=s.material(GHOST)
	skin.set_shader_parameter("tint",tint)
	skin.set_shader_parameter("body",.42)
	if is_instance_valid(u.get("body")):u.body.material_overlay=skin
	for i in 3:
		var twin=u.model.duplicate()
		twin.top_level=true
		s.home.add_child(twin)
		var m=s.material(GHOST)
		m.set_shader_parameter("tint",tint)
		m.set_shader_parameter("body",.50)
		m.set_shader_parameter("gain",.0)
		for o in twin.find_children("*","MeshInstance3D",true,false):
			o.visible=true
			o.material_override=m
			o.material_overlay=null
			o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			o.ignore_occlusion_culling=true
		var player=twin.get_node_or_null("AnimationPlayer")
		if player and player.has_animation("idle"):player.play("idle")
		twin.visible=false
		own(twin,false)
		twins.append([twin,m])
func play(t):
	var u=g.by_id(z.unit)
	var rise=smoothstep(.05,.75,t)
	var stay=1.-smoothstep(.0,.35,t-gone_at)
	if glow:
		glow.light_energy=g.fx.test_gain*(3.4*exp(-maxf(.0,t-.3)*1.3)*smoothstep(.0,.3,t)+1.6*rise)*stay
		if u:glow.position=w.spot(u.p,.95)
	soil.material_override.set_shader_parameter("anchor",u.p if u else z.p)
	soil.material_override.set_shader_parameter("gain",smoothstep(.0,.3,t)*stay)
	if skin:
		skin.set_shader_parameter("now",t)
		skin.set_shader_parameter("fill",rise)
		skin.set_shader_parameter("gain",.80*stay)
	if !u or !is_instance_valid(u.get("model")) or gone:
		for row in twins:row[0].visible=false
		return
	var from0:Transform3D=u.model.global_transform
	var up=w.up(u.p)
	for i in twins.size():
		var k=fposmod((t-.55)/BEAT+i/3.,1.)
		var born=t-.55-(1.-i/3.)*BEAT*(1. if i else .0)
		var on=t>.55 and (born>.0 or i==0)
		twins[i][0].visible=on
		if !on:continue
		# Each copy steps out sideways and grows a little, like a ring in water.
		var way=from0.basis.x.normalized()*(1. if i%2 else -1.)
		if i==2:way=from0.basis.z.normalized()*-1.
		var size=s.tune("echo",1.12)*(1.+.40*k)
		twins[i][0].global_transform=Transform3D(from0.basis*size,from0.origin+way*(.25+1.25*k)+up*.02)
		twins[i][1].set_shader_parameter("now",t)
		twins[i][1].set_shader_parameter("gain",smoothstep(.0,.12,k)*(1.-smoothstep(.55,1.,k)))
func finish():
	super()
	gone=true
	var u=g.by_id(z.unit)
	var p=u.p if u else z.p
	var t=g.elapsed-t0
	gone_at=t
	var parts=[]
	for i in 110:
		parts.append(s.spark(s.at(p+Vector2.from_angle(r(.0,TAU))*r(.0,.35),r(.1,1.15)),Vector3(r(-.9,.9),r(.2,1.2),r(-.9,.9)),r(.022,.044),t+r(.0,.15),r(1.2,2.6),Color(1.,.80,.40,.95),2.1,.55,1.4,.15,.3))
	own(s.cards(p,parts,s.SPARK,null,4.))
