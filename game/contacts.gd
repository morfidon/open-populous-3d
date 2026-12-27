extends RefCounted

# Small contact effects share one mesh and draw. Nothing here changes
# simulation state or owns a gameplay clock.
const BACKDROP=preload("res://storm_art.gd")
const SHEET=preload("res://contact.gdshader")
const CAP=40
const LIMIT=.84
const KIND={
	"wave":0, "tsunami":0,
	"shock":1, "skyfire":1, "tempest":1, "lightning":1,
	"fire":2, "flare":2,
	"meteor":3, "firestorm":3, "caldera":3,
	"gale":4, "gust":4,
	"quake":5, "earthquake":5,
	"arrow":6, "volley":6, "timber":6,
	"punch":7, "melee":7,
	"magic":8, "miasma":9, "stoop":10,
}
var g
var w
var mesh=MultiMesh.new()
var view=MultiMeshInstance3D.new()
var mat=ShaderMaterial.new()
var live=[]
const FLASH={1:Color("8ac4ff"),2:Color("ff8527"),3:Color("ff6017"),8:Color("be91ff")}
var lights=[]
var sequence=0

func _init(parent,game):
	g=game
	w=g.world
	mat.shader=SHEET
	mat.render_priority=4
	mat.set_shader_parameter("struck",preload("res://looks.gd").on("hit_sparks"))
	mat.set_shader_parameter("field",w.tex)
	mat.set_shader_parameter("grain",BACKDROP.noise_map)
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=BACKDROP.templates.contacts
	mesh.instance_count=CAP
	mesh.visible_instance_count=0
	view.multimesh=mesh
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb=AABB(Vector3(-62,-62,-62),Vector3.ONE*124.)
	view.material_override=mat
	view.visible=false
	parent.add_child(view)
	for j in 4:
		var lamp=g.fx.radiance(parent,Color.WHITE,2.1,.0,.0,1.52)
		lamp.visible=false
		lights.append({"node":lamp,"life":-.1})

func glint(p,family,scale0,height):
	if !FLASH.has(family):return
	for flash in lights:
		if flash.life>g.elapsed:continue
		var lamp=flash.node
		lamp.position=w.spot(p,maxf(.53,height+.273))
		lamp.light_color=FLASH[family]
		lamp.omni_range=clampf(2.56*scale0,1.51,4.52)
		lamp.visible=true
		flash.power=scale0*(3.25 if family==3 else 2.03)
		flash.life=g.elapsed+.291
		return

func place(slot,stamp):
	mesh.set_instance_transform(slot,stamp[0])
	mesh.set_instance_custom_data(slot,stamp[1])

func hit(p,cause,velocity=Vector2.ZERO,scale0=1.,height=.0):
	var family=KIND.get(cause,-1)
	if family<0:return false
	if g.fx.hushed and family in [1,3,4,5,8]:return true
	if g.distance_gain(p)<.026 or g.cam.position.dot(w.up(p))<w.R-7.:return true
	# Large impacts take priority over background jabs.
	var slot=live.size()
	if slot>=CAP:
		if family>=6:return true
		slot=0
		for i in CAP:
			if live[i][1].b>=6:
				slot=i
				break
			if live[i][2]<live[slot][2]:slot=i
	sequence+=1
	var angle=velocity.angle() if velocity.length_squared()>.00001 else fposmod(sequence*2.39996323,TAU)
	var frame=w.frame(p)*Basis(Vector3.UP,-angle)
	var pose=Transform3D(frame.scaled(Vector3.ONE*clampf(scale0,.28,2.38)),w.spot(p,height))
	# Color channels round to 32-bit. Retain the birth tick in full
	# precision so a cast drawn on this same tick cannot age backwards.
	var stamp=[pose,Color(p.x,p.y,family,g.elapsed),g.elapsed]
	if slot==live.size():live.append(stamp)
	else:live[slot]=stamp
	place(slot,stamp)
	glint(p,family,scale0,height)
	return true

func clear():
	live.clear()
	for flash in lights:
		flash.node.visible=false
		flash.life=-.1
	mesh.visible_instance_count=0
	view.visible=false

func render(tail=.0):
	if live.is_empty():return
	var now=g.elapsed+tail
	for flash in lights:
		if !flash.node.visible:continue
		var fade=smoothstep(.0,.291,flash.life-now)
		flash.node.light_energy=flash.power*fade*g.fx.test_gain
		if fade<=.001:flash.node.visible=false
	for i in range(live.size()-1,-1,-1):
		var life=now-live[i][2]
		if life>=.0 and life<LIMIT:continue
		var last=live.pop_back()
		if i<live.size():
			live[i]=last
			place(i,last)
	mesh.visible_instance_count=live.size()
	view.visible=!live.is_empty()
	if view.visible:
		mat.set_shader_parameter("clock",now)
		mat.set_shader_parameter("climate",g.climate.state)
		if g.water:g.water.upload(mat,g.elapsed)
