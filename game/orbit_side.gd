extends RefCounted
# night_side. The planet from outside: cloud shell, night lights and a sun
# that leaves part of the world in the dark. Nothing here exists below 70 m.
const Air=preload("res://atmosphere.gd")
const START=70.
const FULL=96.
var c
var shell:MeshInstance3D
var shade:ShaderMaterial
var map:Image
var lights:ImageTexture
var clear_map:Image
var clearing:ImageTexture
var clear_now=PackedFloat32Array()
var clear_goal=PackedFloat32Array()
var clear_moving=false
var mark=-1
var wait=0.
var far=0.
# Night seen from outside: a pale moon behind the viewer gives roofs, crowns
# and cliffs a lit and a shaded side. Fill is the plain light all round.
var moon=.75
var fill=.58
func _init(climate):
	c=climate
static func reach(distance:float)->float:return smoothstep(START,FULL,distance)

# By day the plain sunlit world is the better picture: all of this belongs to
# the night and fades in with it.
func level()->float:
	var high=reach(c.g.distance) if !c.g.front else reach(c.g.cam.position.length()-c.w.R)
	return high*smoothstep(.15,.7,c.state.x)

func open():
	if shell or DisplayServer.get_name()=="headless" or Air.currents==null:return
	var ball=SphereMesh.new()
	ball.radius=c.w.R+3.2
	ball.height=2.*ball.radius
	ball.radial_segments=96
	ball.rings=48
	shade=ShaderMaterial.new()
	shade.shader=preload("res://orbit_clouds.gdshader")
	shade.set_shader_parameter("currents",Air.currents)
	shell=MeshInstance3D.new()
	shell.name="OrbitClouds"
	shell.mesh=ball
	# Over the trees too: they are drawn among the blended things.
	shade.render_priority=20
	shell.material_override=shade
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	c.add_child(shell)
	map=Image.create_empty(512,256,false,Image.FORMAT_R8)
	lights=ImageTexture.create_from_image(map)
	c.w.sea_mat.set_shader_parameter("night_lights",lights)
	clear_map=Image.create_empty(64,32,false,Image.FORMAT_R8)
	clearing=ImageTexture.create_from_image(clear_map)
	clear_now.resize(64*32)
	clear_goal.resize(64*32)
	shade.set_shader_parameter("clearing",clearing)

# One warm point per house, fire and lamp. Written only when their number or
# their state changes, at most once a second.
func places()->Array:
	var out=[]
	for a in c.lamps:
		if a.get("wet",.0)<=.0:out.append([a.p,1. if a.has("tower") else .8])
	for o in c.g.outposts.records if c.g.outposts else []:
		if o.has("p") and is_instance_valid(o.get("node")):out.append([o.p,.55])
	for o in c.g.dwellings:
		if is_instance_valid(o.get("node")):out.append([o.p,.75])
	if c.g.village and c.g.village.get("visuals") is Dictionary:
		for id in c.g.village.visuals:
			var v=c.g.village.visuals[id]
			if v is Dictionary and is_instance_valid(v.get("node")):out.append([c.w.coords(v.node.position.normalized()),.85])
	return out
func stamp():
	var all=places()
	var sum=all.size()
	for o in all:sum=(sum*31+int(o[0].x*8.)*17+int(o[0].y*8.))&0x7fffffff
	if sum==mark:return
	mark=sum
	map.fill(Color(0.,0.,0.))
	for o in all:
		var at=(o[0]*2.)+Vector2(256.5,128.5)
		for y in range(-6,7):
			for x in range(-6,7):
				var px=Vector2i(at)+Vector2i(x,y)
				if px.y<0 or px.y>255:continue
				px.x=posmod(px.x,512)
				var r=(Vector2(px)+Vector2(.5,.5)-at).length()
				var v=o[1]*(exp(-r*r*.95)+.26*exp(-r*r*.10))
				map.set_pixelv(px,Color(minf(1.,map.get_pixelv(px).r+v),0.,0.))
	lights.update(map)
	# Four metres a texel: a wide soft hole in the cloud over every settlement.
	clear_goal.fill(.0)
	for o in all:
		var at=o[0]*.25+Vector2(32.,16.)
		for y in range(maxi(0,int(at.y)-5),mini(32,int(at.y)+6)):
			for x in range(int(at.x)-5,int(at.x)+6):
				var r=(Vector2(x+.5,y+.5)-at).length_squared()
				var i=y*64+posmod(x,64)
				clear_goal[i]=minf(1.,clear_goal[i]+.9*exp(-r*.16))
	clear_moving=true
# The clouds make room over a few seconds; at once when the view is set.
func part_clouds(instant):
	if !clear_moving:return
	clear_moving=false
	for i in clear_now.size():
		var v=clear_goal[i] if instant else move_toward(clear_now[i],clear_goal[i],.04)
		if v!=clear_goal[i]:clear_moving=true
		if v==clear_now[i]:continue
		clear_now[i]=v
		clear_map.set_pixel(i%64,i/64,Color(v,.0,.0))
	clearing.update(clear_map)

func update(dt,star,t,instant):
	far=level()
	var gone=far<=.001
	if gone:
		if shell and shell.visible:
			shell.visible=false
			c.w.sea_mat.set_shader_parameter("outside",.0)
		return
	open()
	if !shell:return
	shell.visible=true
	shade.set_shader_parameter("star",star)
	shade.set_shader_parameter("gain",far)
	shade.set_shader_parameter("hours",t)
	shade.set_shader_parameter("wet",c.state.w)
	c.w.sea_mat.set_shader_parameter("outside",far)
	var opened=mark==-1
	wait-=dt
	if instant or wait<=.0:
		wait=1.
		# Trees and roofs answer with a trace of starlight, only seen from out here.
		for bank in [c.materials,c.g.mats,c.w.plant_mats]:
			for id in bank:
				if bank[id] is ShaderMaterial:bank[id].set_shader_parameter("look_night",true)
		stamp()
	part_clouds(instant or opened)
