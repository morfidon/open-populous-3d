extends RefCounted

# Mission 7. The rules raise a bank of ground to walk on. This lays the ice
# over it, so the inlet looks frozen and not filled in. Pictures only, built
# from the saved ground and one saved number (where, and which way).
const Looks=preload("res://looks.gd")
const STEP=.3
const ACROSS=15
const DOWN=-20
const UP=29
const HZ=40.
var props
var g
var w
var v:
	get:return props.v
var sheet=null
var shade
var key=0
var rebuilt=0
var opened=-1.

func _init(owner_props):
	props=owner_props
	g=props.g
	w=props.w

# One whole number for the save: half steps of the place, 64 bearings.
static func pack(p,axis):
	var turn=posmod(roundi(axis.angle()/TAU*64.),64)
	return ((roundi(p.y*2.)+128)*512+roundi(p.x*2.)+256)*64+turn

static func unpack(n):
	var cell=n/64
	return [Vector2(cell%512-256,cell/512-128)*.5,Vector2.from_angle(n%64*TAU/64.)]

func render(_dt):
	var n=v.state.memory.get("ice7",0) if v.index==6 and Looks.on("frozen_inlet") else 0
	if n==0:
		if sheet:
			sheet.queue_free()
			sheet=null
		key=0
		return
	if n!=key:
		key=n
		_open()
	var mark=null
	if v.page()=="v7d":
		for m in v.state.marks:
			if m.id=="ice":mark=m
	var front=99.
	var crack=0.
	if mark:
		front=-7.+(props.now()-mark.at)/HZ*5.5
		if mark.done:crack=clampf((props.now()-v.state.aux.get("cracked",0))/(HZ*9.),0.,1.)
	sheet.visible=crack<1.
	shade.set_shader_parameter("front",front)
	shade.set_shader_parameter("crack",crack*crack*.4+crack*.6)
	# The ground under it moves for a second or two, then never again.
	if !w.edits.is_empty():rebuilt=3
	if rebuilt>0:
		rebuilt-=1
		_lay(crack)

func _open():
	if sheet==null:
		sheet=MeshInstance3D.new()
		sheet.name="FrozenInlet"
		sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade=ShaderMaterial.new()
		shade.shader=preload("res://story_ice.gdshader")
		sheet.material_override=shade
		g.board.add_child(sheet)
	shade.set_shader_parameter("seed",float(key%97))
	_lay(0.)

func _lay(crack):
	var where=unpack(key)
	var p=where[0]
	var axis=where[1]
	var across=axis.orthogonal()
	var spots=PackedVector3Array()
	var norms=PackedVector3Array()
	var tans=PackedFloat32Array()
	var uv=PackedVector2Array()
	var land=PackedVector2Array()
	var tris=PackedInt32Array()
	var wide=ACROSS*2+1
	for j in range(DOWN,UP+1):
		var along=j*STEP
		for i in range(-ACROSS,ACROSS+1):
			var side=i*STEP
			var q=p+axis*along+across*side
			var ground=w.altitude(q)
			# A shelf wider than the bank hides its steep brown sides.
			var shelf=.42*(1.-smoothstep(1.3,3.1,absf(side)))*(1.-smoothstep(4.4,6.6,along))*(1.-crack)+.13
			var up=w.up(q)
			spots.append(up*(w.R+maxf(shelf,ground+.07)))
			norms.append(up)
			var t=w.frame(q).x
			tans.append_array([t.x,t.y,t.z,1.])
			uv.append(Vector2(side,along))
			# Real shore is higher than the bank and stays snow.
			var beach=smoothstep(.62,.95,ground)
			if along<-3.2:beach=maxf(beach,smoothstep(.14,.5,ground)*smoothstep(-3.2,-5.4,along))
			land.append(Vector2(beach,0.))
	# Clockwise from above, whichever way the inlet runs.
	var out=(spots[wide]-spots[0]).cross(spots[1]-spots[0]).dot(norms[0])<0.
	for j in UP-DOWN:
		for i in wide-1:
			var a=j*wide+i
			tris.append_array([a,a+wide,a+1,a+1,a+wide,a+wide+1] if out else [a,a+1,a+wide,a+1,a+wide+1,a+wide])
	var rows=[]
	rows.resize(Mesh.ARRAY_MAX)
	rows[Mesh.ARRAY_VERTEX]=spots
	rows[Mesh.ARRAY_NORMAL]=norms
	rows[Mesh.ARRAY_TANGENT]=tans
	rows[Mesh.ARRAY_TEX_UV]=uv
	rows[Mesh.ARRAY_TEX_UV2]=land
	rows[Mesh.ARRAY_INDEX]=tris
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rows)
	sheet.mesh=mesh
