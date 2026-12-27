extends RefCounted

# A few low tidal banks, fixed to their shores. The volume is independent of
# camera tracking, world simulation, gameplay random numbers and saved data.
const Air=preload("res://atmosphere.gd")
const CAP=24
const LIFT=.59
var anchors:Array[Vector2]=[]
var layer:MultiMeshInstance3D
var material:ShaderMaterial
var amount=.0

func _init(parent,world):
	if Air.currents==null:return
	# Crossings first, then an interleaved search from the main islands.
	# Every bank needs a genuine sea-level crossing, not just low terrain.
	for p in world.BRIDGES:
		seek(world,p,(world.BASE-p).normalized())
	var points=[world.BASE,world.RED,world.GATES[0],world.GATES[1],world.ISLET,world.REACH,world.CROWN]
	for j in 8:
		for i in points.size():
			seek(world,points[i],Vector2.from_angle(2.39996323*j+1.93*i-.78))
			if anchors.size()==CAP:break
		if anchors.size()==CAP:break
	if anchors.is_empty():return
	var shell=SphereMesh.new()
	shell.radius=1.
	shell.height=2.
	shell.radial_segments=14
	shell.rings=6
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=shell
	mm.instance_count=anchors.size()
	for i in anchors.size():
		var p=anchors[i]
		var east=Vector2(1./maxf(.42,cos(p.y/world.R)),.0)
		var slope=Vector2(world.altitude(p+east)-world.altitude(p-east),world.altitude(p+Vector2.DOWN)-world.altitude(p-Vector2.DOWN))
		var a=fposmod(.092+i*.618034,1.)
		var b=fposmod(.47+i*.343146,1.)
		# Long axis follows the tideline. Vary width, wake and drift by bank.
		var turn=-slope.angle()+PI*.5+.35*(b-.5)
		var size=Vector3(5.15+1.84*b,1.14+.34*a,2.4+.68*a)
		var normal=world.up(p)
		var basis=world.frame(p).rotated(normal,turn).scaled_local(size)
		mm.set_instance_transform(i,Transform3D(basis,normal*(world.R+LIFT)))
		mm.set_instance_custom_data(i,Color(a,b,fposmod(.28+i*.754878,1.),1.))
	material=ShaderMaterial.new()
	material.shader=preload("res://shore_mist.gdshader")
	material.set_shader_parameter("currents",Air.currents)
	layer=MultiMeshInstance3D.new()
	layer.name="ShoreMist"
	layer.multimesh=mm
	layer.material_override=material
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	layer.visible=false
	parent.add_child(layer)

func seek(w,start:Vector2,step:Vector2):
	var p=start
	var h=w.altitude(p)
	for i in 17:
		var q=p+step*1.25
		if absf(q.y)>w.latitude_cap:return
		var land=w.altitude(q)
		if (h>.0)!=(land>.0):
			var dir=step if land<=.0 else -step
			var edge=p.lerp(q,h/(h-land))+dir*.54
			var normal=w.up(edge)
			for other in anchors:
				if normal.distance_to(w.up(other))*w.R<8.6:return
			for avoid in [w.BASE,w.RED,w.VENT,w.GATES[0],w.GATES[1],w.CROWN,w.REACH]:
				if edge.distance_squared_to(avoid)<32.:return
			anchors.append(edge)
			return
		p=q
		h=land

func update(dt,t,c,light:Vector3,instant):
	if layer==null:return
	var state=c.state
	# The sun rises at 120 in a 144-second day. The last of the mist
	# burns away by high sun. Only rainfall brings it back midday.
	var phase=absf(fposmod(t-128.+72.,144.)-72.)
	var dawn=1.-smoothstep(5.,25.,phase) if c.override_weather==0 else .0
	var wet=state.w*(1.-state.z)
	var target=maxf(dawn*(1.-.75*state.z),wet*.86)*(1.-state.y)*(1.-.88*state.x)
	amount=lerpf(amount,target,1. if instant else 1.-exp(-dt*.53))
	var height=c.g.cam.position.length()-c.w.R
	var strength=amount*c.strength*(1.-smoothstep(30.,54.,height))
	layer.visible=strength>.003
	if !layer.visible:return
	# Fade into cool silver in the rain. Only the thin morning edge
	# catches the honey light, with a much weaker rim under cloud.
	var tint=Vector3(.69,.78,.85).lerp(Vector3(.99,.79,.59),c.dusk*.81)
	tint=tint.lerp(Vector3(.51,.65,.76),wet)*(1.-.54*state.x)
	material.set_shader_parameter("air",Vector4(t,strength,wet,LIFT))
	material.set_shader_parameter("tint",tint)
	material.set_shader_parameter("sunward",light)
