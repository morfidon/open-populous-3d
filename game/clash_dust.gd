extends MultiMeshInstance3D
# Dust that people kick up where they really fight. It reads the battle and
# never writes to it, uses its own random stream and costs one draw call.
const COUNT=56
const REACH=30.
const PULSE=.09
var c
var g
var w
var rng=RandomNumberGenerator.new()
var paint=ShaderMaterial.new()
var clock=1.
var wait=.0
var slot=0
var last=-9.
var born=0

func _init(climate):
	c=climate
	g=c.g
	w=c.w
	rng.seed=7341
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=QuadMesh.new()
	multimesh.instance_count=COUNT
	for i in COUNT:multimesh.set_instance_custom_data(i,Color(-99.,.0,1.,.0))
	paint.shader=preload("res://clash_dust.gdshader")
	paint.set_shader_parameter("currents",preload("res://atmosphere.gd").currents)
	material_override=paint
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb=AABB(Vector3.ONE*-400.,Vector3.ONE*800.)
	visible=false

# Wet or snowed ground gives little dust, water none.
func step(dt,focus,near,wet,frost):
	clock+=dt
	wait-=dt
	if visible:
		paint.set_shader_parameter("clock",clock)
		if clock-last>2.2:visible=false
	if wait>.0:return
	wait=PULSE
	var strength=near*(1.-.88*wet)
	if strength<.08 or g.state!="play" or g.units.is_empty():return
	var made=0
	# A fixed number of looks: a big clash answers often, a duel now and then.
	for i in 16:
		var u=g.units[rng.randi_range(0,g.units.size()-1)]
		if u.hp<=.0 or !u.foe or u.foe_type!="unit" or u.get("air",.0)>.0:continue
		if focus.distance_squared_to(u.p)>REACH*REACH:continue
		var foe=g.by_id(u.foe)
		if !foe or foe.hp<=.0 or foe.p.distance_squared_to(u.p)>.72:continue
		if !g.visible_at(u.p):continue
		var p=u.p.lerp(foe.p,rng.randf_range(.1,.6))
		if w.altitude(p)<.14:continue
		puff(p,strength*rng.randf_range(.44,.68))
		made+=1
		if made>2:break
	if made:
		paint.set_shader_parameter("tone",Color("b39c78").lerp(Color("e4e9ee"),frost))

func puff(p,strength):
	multimesh.set_instance_transform(slot,Transform3D(w.frame(p),w.spot(p,.0)))
	multimesh.set_instance_custom_data(slot,Color(clock,rng.randf(),rng.randf_range(1.2,2.0),strength))
	slot=(slot+1)%COUNT
	born+=1
	last=clock
	if !visible:
		visible=true
		paint.set_shader_parameter("clock",clock)
