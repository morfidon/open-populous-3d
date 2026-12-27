extends RefCounted

# Mission 6 seen from above: a sea of cloud around the summit that opens a
# third at a time while the stone wakes, sails making for the village, and
# the two lamps that sweep the high road. Pictures only. Every one of them
# is a function of the saved state.
const Posts=preload("res://kinds/posts.gd")
const LAYER=2.75
const LAMP=2.75     # the lamp in a lookout, over the ground
const Looks=preload("res://looks.gd")
var props
var g
var w
var v:
	get:return props.v
var cloud=null
var shade
var fans=[]
var beams=[]
var spots=[]

func _init(owner_props):
	props=owner_props
	g=props.g
	w=props.w

func render(dt):
	_cloudsea()
	_sails()
	_lamps(dt)

func _cloudsea():
	var beat=v.page()
	var open=Vector3.ZERO
	if !Looks.on("cloud_sea"):beat=""
	if beat=="v6b":open=v.scene_job().thirds(props.now())
	elif beat!="v6a":
		if cloud:
			cloud.queue_free()
			cloud=null
		return
	if cloud==null:_spread()
	# A third of the view at a time, starting with the west.
	shade.set_shader_parameter("thirds",open)
	shade.set_shader_parameter("now",props.now()*.025)
	shade.set_shader_parameter("night",g.climate.state.x)

func _spread():
	# A true sphere like the globe itself. The shader works out the chart.
	var ball=SphereMesh.new()
	ball.radius=w.R+LAYER
	ball.height=ball.radius*2.
	ball.radial_segments=192
	ball.rings=95
	cloud=MeshInstance3D.new()
	cloud.name="CloudSea"
	cloud.mesh=ball
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade=ShaderMaterial.new()
	shade.shader=preload("res://story_cloudsea.gdshader")
	shade.set_shader_parameter("home",g.BASE)
	shade.set_shader_parameter("crown",w.CROWN)
	shade.set_shader_parameter("globe",w.R)
	shade.set_shader_parameter("edge",Vector2(minf(w.span,130.),68.)*.5)
	cloud.material_override=shade
	g.board.add_child(cloud)

func _sails():
	if v.action()!="overlook":return
	var job=v.scene_job()
	for m in v.state.marks:
		if !m.id.begins_with("boat"):continue
		var t=(props.now()-m.at)/(job.ROW*40.)
		if t<0. or m.done:continue
		var lane=v.sea_lane(m.p)
		var ends=v.berth_at(m.p)
		var p=lane[1].lerp(ends.sea if ends else lane[0].lerp(lane[1],.06),smoothstep(-.05,1.,minf(1.,t)))
		props.show(p,lane[0]-lane[1],true,.9)

# A soft fan of lamplight on the ground, bent over every rise.
func _lamps(dt):
	_searchlight(dt)
	# A crew that was talked round has put its lamp out, and it stays out.
	for r in v.state.posts:
		var t=g.combat.watch.get_id(r.id)
		if t:t.doused=t.origin_team==-1 and Looks.on("lookout_beam")
	if v.action()!="posts" or !Looks.on("lookout_beam"):
		for f in fans:f.visible=false
		for l in spots:l.visible=false
		return
	var rows=v.scene_job().posts()
	while fans.size()<rows.size():_fan()
	var west=v.locate("west")
	for i in fans.size():
		var f=fans[i]
		var on=i<rows.size() and rows[i].done==0 and g.visible_at(rows[i].p)
		beams[i]=move_toward(beams[i],1. if on else 0.,dt*1.4)
		f.visible=beams[i]>.01
		spots[i].visible=f.visible
		if !f.visible or i>=rows.size():continue
		f.set_instance_shader_parameter("power",beams[i]*(1.5 if v.state.aux.get("noticed",0)>8 else 1.))
		# Two lamps, one mesh a frame.
		if f.mesh and i%2!=Engine.get_process_frames()%2:continue
		var p=rows[i].p
		var face=Posts.facing(p,g.RED,west,i,props.now())
		var ahead=p+Vector2.from_angle(face)*Posts.REACH*.62
		var lamp=w.up(p)*(w.R+maxf(0.,w.altitude(p))+LAMP)
		spots[i].position=lamp
		spots[i].basis=Basis.looking_at(w.spot(ahead)-lamp,w.up(p))
		spots[i].light_energy=beams[i]*lerpf(2.,7.,g.climate.state.x)
		if !f.mesh:f.mesh=ImmediateMesh.new()
		var st=f.mesh
		st.clear_surfaces()
		st.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings=7
		var parts=9
		var grid=[]
		for r in rings+1:
			var row=[]
			for a in parts+1:
				var q=p+Vector2.from_angle(face+(float(a)/parts-.5)*2.*Posts.WIDTH)*lerpf(.7,Posts.REACH,float(r)/rings)
				row.append([w.up(q)*(w.R+maxf(.02,w.altitude(q))+.07),Vector2(float(a)/parts,float(r)/rings)])
			grid.append(row)
		# The shaft in the air, from the lamp down to the edge of the pool.
		for a in parts:
			for k in [[0,a],[1,a],[1,a+1]]:
				st.surface_set_uv(Vector2((k[1]+(.5 if k[0]==0 else 0.))/parts,k[0]+1.))
				st.surface_add_vertex(lamp if k[0]==0 else grid[rings][k[1]][0])
		for r in rings:
			for a in parts:
				for k in [[r,a],[r,a+1],[r+1,a],[r,a+1],[r+1,a+1],[r+1,a]]:
					var item=grid[k[0]][k[1]]
					st.surface_set_uv(item[1])
					st.surface_add_vertex(item[0])
		st.surface_end()

func _fan():
	var f=MeshInstance3D.new()
	f.name="LookoutLamp"
	f.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=ShaderMaterial.new()
	m.shader=preload("res://story_lampfan.gdshader")
	f.material_override=m
	g.board.add_child(f)
	fans.append(f)
	var l=SpotLight3D.new()
	l.light_color=Color("ffc070")
	l.spot_range=10.
	l.spot_angle=27.
	l.spot_attenuation=.6
	l.spot_angle_attenuation=.8
	l.shadow_enabled=false
	g.board.add_child(l)
	spots.append(l)
	beams.append(0.)

# The scout balloon over the road carries a lamp of its own.
var pool=null
var glow=0.
func _searchlight(dt):
	var c=v.scene_job().scout() if v.action()=="windwalk" else null
	glow=move_toward(glow,1. if c and c.alt>1.5 else 0.,dt)
	if glow<=.01:
		if pool:pool.visible=false
		return
	if pool==null:
		pool=SpotLight3D.new()
		pool.light_color=Color("ffc878")
		pool.spot_range=9.
		pool.spot_angle=46.
		pool.spot_attenuation=.5
		pool.spot_angle_attenuation=.7
		pool.shadow_enabled=false
		g.board.add_child(pool)
	pool.visible=true
	pool.light_energy=5.*glow
	if c:
		var up=w.up(c.p)
		pool.position=up*(w.R+c.alt+.2)
		pool.basis=Basis.looking_at(-up,w.frame(c.p).z)
