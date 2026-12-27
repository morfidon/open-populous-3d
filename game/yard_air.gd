extends RefCounted
# What lives in the air of the two workshops: warm paper lanterns under the
# awning of a boatyard, and in winter a little steam over the vats of a dye
# house. Reads the village, never writes to it. The list refreshes twice a
# second, far from the view nothing is drawn.
const Paper=preload("res://sky_lanterns.gd")
const REACH=34.
# In the metres of models/boatyard.glb: one hangs from the front beam beside the
# bow, one from the canvas over the stern. Where the cord is tied, its length.
const HOOKS=[[Vector3(-.40,.985,.89),.035],[Vector3(.42,1.13,-.42),.10]]
const LAMP=.36
const TALL=.265    # from the middle of the paper to its crown, at size 1
# Where the vats stand, for the steam. Middle of the bath and its half width.
const VATS=[[Vector3(.86,.222,.58),.19],[Vector3(1.055,.222,.03),.19],[Vector3(.92,.186,-.50),.165]]
var c
var g
var w
var yards={}
var wait=.0
var ready=false

func _init(climate):
	c=climate
	g=c.g
	w=c.w
	ready=DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("homes_live")

func refresh(focus):
	if !g.village:return
	var seen={}
	for s in g.village.sites:
		if s.kind not in ["boatyard","dyehouse"] or s.state!="ready":continue
		var v=g.village.visuals.get(s.id)
		if !v or !is_instance_valid(v.node) or v.node.get_child_count()==0:continue
		seen[s.id]=true
		var y=yards.get(s.id)
		if y and y.node!=v.node:
			drop(y)
			y=null
		if !y:
			y=boat(v.node) if s.kind=="boatyard" else dye(v.node)
			if y.is_empty():continue
			y.node=v.node
			y.kind=s.kind
			y.p=s.p
			y.level=.0
			y.age=fposmod(s.id*2.37,9.)
			yards[s.id]=y
		y.open=!s.has("frame_done")
		y.near=focus.distance_to(s.p)<REACH
	for id in yards.keys():
		# A yard that falls takes its lanterns along, they go out on the way.
		if seen.has(id):continue
		yards[id].open=false
		if yards[id].level<=.0 or !is_instance_valid(yards[id].node):
			drop(yards[id])
			yards.erase(id)

func boat(node):
	var mesh=node.get_child(0).mesh
	if !mesh.has_meta("seat"):return {}
	var pose=mesh.get_meta("seat")
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=Paper.geometry()
	mm.instance_count=HOOKS.size()
	var o=MultiMeshInstance3D.new()
	o.multimesh=mm
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb=AABB(Vector3(-1.2,.2,-1.4),Vector3(2.4,1.4,2.8))
	node.add_child(o)
	var cords=SurfaceTool.new()
	cords.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hang=[]
	for h in HOOKS:
		var tie=pose*h[0]
		hang.append(tie)
		for k in 3:
			var a=Vector3(cos(k*TAU/3.),.0,sin(k*TAU/3.))*.006
			var b=Vector3(cos((k+1)*TAU/3.),.0,sin((k+1)*TAU/3.))*.006
			for p in [a+Vector3.UP*.03,b+Vector3.UP*.03,b-Vector3.UP*(h[1]+.01),a+Vector3.UP*.03,b-Vector3.UP*(h[1]+.01),a-Vector3.UP*(h[1]+.01)]:
				cords.set_normal(a.normalized())
				cords.set_color(Color(.16,.10,.05))
				cords.add_vertex(tie+p)
	var cord=MeshInstance3D.new()
	cord.mesh=cords.commit()
	cord.material_override=g.craft.material
	cord.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(cord)
	var light=OmniLight3D.new()
	light.light_color=Color("ffae57")
	light.omni_range=2.9
	light.omni_attenuation=1.1
	light.light_specular=.3
	light.light_volumetric_fog_energy=.2
	light.shadow_enabled=false
	light.visible=false
	node.add_child(light)
	light.position=pose*Vector3(-.34,.74,.52)
	return {"paper":o,"light":light,"cord":cord,"hang":hang}

func dye(node):
	var clouds=[]
	for row in VATS:
		var plume=c.cloud(4,3,c,.17+.35*(row[1]-.165))
		plume.set_instance_shader_parameter("hearth",.55)
		plume.set_instance_shader_parameter("steam",1.)
		plume.visible=false
		clouds.append([plume,row[0]])
	return {"clouds":clouds}

func drop(y):
	for key in ["paper","light","cord"]:
		if y.has(key) and is_instance_valid(y[key]):y[key].queue_free()
	for row in y.get("clouds",[]):
		if is_instance_valid(row[0]):row[0].queue_free()

func step(dt,focus,near,night,dusk,frost):
	if !ready:return
	wait-=dt
	if wait<=.0:
		wait=.5
		refresh(focus)
	for id in yards:
		var y=yards[id]
		if !is_instance_valid(y.node):continue
		y.age+=dt
		var veil=1.-(g.sight.fraction(y.node) if g.sight else .0)
		if y.kind=="boatyard":
			# Hung up and lit at sundown, taken in again in the morning.
			# While the awning is drawn back for a launch they are down as well.
			var goal=smoothstep(.14,.55,night+dusk*.62) if y.open and !y.node.has_meta("drawn") else .0
			y.level=move_toward(y.level,goal,dt*(.7 if y.open and !y.node.has_meta("drawn") else 2.2))
			var show=y.near and near>.05 and veil>.02 and y.level>.01
			y.paper.visible=show
			y.cord.visible=show and veil>.5 and y.level>.3
			y.light.visible=show
			if !show:continue
			var t=y.age
			for i in y.hang.size():
				var sway=Basis(Vector3.RIGHT,.05*sin(t*1.31+i*2.))*Basis(Vector3.BACK,.045*sin(t*1.07+i*4.))
				var arm=HOOKS[i][1]+TALL*LAMP
				y.paper.multimesh.set_instance_transform(i,Transform3D(sway*Basis(Vector3.UP,i*1.9).scaled(Vector3.ONE*LAMP),y.hang[i]-sway.y*arm))
				var heat=(.90+.07*sin(t*8.1+i*3.)+.05*sin(t*13.7+i))*y.level
				y.paper.multimesh.set_instance_custom_data(i,Color(t+i*7.,.85,veil*smoothstep(.0,.5,y.level),heat))
			y.light.light_energy=1.15*y.level*veil*near*(.94+.04*sin(t*7.3)+.03*sin(t*11.9))
		else:
			y.level=move_toward(y.level,smoothstep(.25,.85,frost) if y.open else .0,dt*(.35 if y.open else 2.))
			var density=y.level*near*veil*.62
			for row in y.clouds:
				var show=y.near and density>.006
				row[0].visible=show
				if show:
					var at=y.node.global_transform*row[1]
					row[0].transform=Transform3D(w.frame(y.p).scaled(row[0].scale),at)
					row[0].set_instance_shader_parameter("density",density)
