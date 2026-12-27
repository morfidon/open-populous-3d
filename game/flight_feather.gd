extends RefCounted

# Shared, true-scale models. +Z points through the bill, +Y through the
# back, X crosses the shoulders. Wings bend in flightlife.gdshader.
# UV.y selects the joint, UV.x marks the macaw's mutable plumage.
var macaw=false
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var uv=PackedVector2Array()
var colours=PackedColorArray()
var indices=PackedInt32Array()
var part=.0
var dye=.0

func assemble(tropical):
	macaw=tropical
	body()
	for side in [-1,1]:
		wing(side)
		foot(side)
	tail()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func point(p,n,c):
	vertices.append(p)
	normals.append(n.normalized())
	colours.append(c)
	uv.append(Vector2(dye,part))
	return vertices.size()-1

# Godot's front face is clockwise with the outward normal facing the eye.
func tri(i,j,k):
	var n=(vertices[j]-vertices[i]).cross(vertices[k]-vertices[i])
	if n.length_squared()<1.e-16:return
	indices.append(i)
	if n.dot(normals[i]+normals[j]+normals[k])<.0:
		indices.append(j)
		indices.append(k)
	else:
		indices.append(k)
		indices.append(j)

func quad(i,j,k,l):
	tri(i,j,k)
	tri(i,k,l)

# Tapered cross sections (fore, height, half breadth, half depth).
# Mantle and white breast wrap around the same smooth shell.
func shell(rows,count,back,breast,kind=0):
	var start=vertices.size()
	for i in rows.size():
		var a=rows[i]
		var before=rows[maxi(0,i-1)]
		var after=rows[mini(i+1,rows.size()-1)]
		var slope=(after-before)/(after.x-before.x)
		for j in count:
			var t=TAU*j/count
			var x=cos(t)
			var y=sin(t)
			var v=Vector3(x*a.z,a.y+y*a.w,a.x)
			var n=Vector3(x*a.w,y*a.z,.0)
			n.z=-n.x*x*slope.z-n.y*(slope.y+y*slope.w)
			var c=breast.lerp(back,smoothstep(-.32,.42,y))
			if kind==1:
				if !macaw:
					c=c.lerp(Color("fffbec"),smoothstep(.028,.114,a.x))
					c=c.lerp(Color("566b83"),.15*smoothstep(.72,.97,y)*(1.-smoothstep(.062,.12,a.x)))
				else:
					c=c.lerp(Color("ac1728"),.32*smoothstep(.4,.96,-y))
					c=c.lerp(Color("ff9231"),.32*smoothstep(.108,.177,a.x))
			point(v,n,c)
		if i:
			for j in count:
				var p=start+(i-1)*count+j
				var k=start+(i-1)*count+(j+1)%count
				quad(p,k,k+count,p+count)
	var end=start+(rows.size()-1)*count
	var root=point(Vector3(.0,rows[0].y,rows[0].x),Vector3.FORWARD,breast)
	var nose=point(Vector3(.0,rows[-1].y,rows[-1].x),Vector3.BACK,back)
	for j in count:
		tri(root,start+j,start+(j+1)%count)
		tri(nose,end+j,end+(j+1)%count)

func rod(a,b,r,s,c,count=6):
	var z=a.direction_to(b)
	var x=z.cross(Vector3.UP if absf(z.y)<.9 else Vector3.RIGHT).normalized()
	var y=z.cross(x)
	var n=vertices.size()
	var tip=point(b,z,c)
	for j in count:
		var t=TAU*j/count
		var d=x*cos(t)+y*sin(t)
		point(a+d*r,d,c.darkened(.11))
		point(b+d*s,(d+z*.13).normalized(),c)
	for j in count:
		var k=n+1+j*2
		var l=n+1+((j+1)%count)*2
		quad(k,l,l+1,k+1)
		tri(tip,k+1,l+1)

func body():
	part=.0
	dye=1. if macaw else .0
	if macaw:
		shell([Vector4(-.139,.004,.012,.015),Vector4(-.081,.0,.042,.044),
			Vector4(-.026,.0,.058,.058),Vector4(.025,.003,.059,.064),
			Vector4(.074,.022,.047,.052),Vector4(.103,.057,.046,.048),
			Vector4(.136,.06,.044,.043),Vector4(.16,.057,.029,.03),
			Vector4(.167,.052,.016,.018)],12,Color("d6292b"),Color("fa4825"),1)
	else:
		shell([Vector4(-.153,.014,.013,.012),Vector4(-.119,.009,.033,.027),
			Vector4(-.054,.003,.056,.046),Vector4(.016,.0,.061,.055),
			Vector4(.069,.008,.052,.051),Vector4(.105,.029,.034,.037),
			Vector4(.137,.047,.033,.035),Vector4(.162,.049,.03,.032),
			Vector4(.183,.042,.019,.019)],12,Color("a8b7c8"),Color("fffbed"),1)
	dye=.0
	if macaw:
		# Ivory upper mandible rolls well below the black lower jaw.
		shell([Vector4(.15,.049,.021,.021),Vector4(.17,.057,.029,.03),
			Vector4(.189,.051,.023,.024),Vector4(.2,.033,.013,.019),
			Vector4(.204,.018,.004,.009)],8,Color("ffe2aa"),Color("936446"))
		rod(Vector3(.0,.034,.153),Vector3(.0,.022,.191),.02,.009,Color("2e2024"))
		rod(Vector3(.0,.027,.201),Vector3(.0,.009,.194),.011,.002,Color("281d22"))
	else:
		shell([Vector4(.174,.043,.018,.014),Vector4(.203,.041,.013,.009),
			Vector4(.227,.04,.011,.01),Vector4(.238,.034,.004,.004)],
			7,Color("ffcc4a"),Color("e27b22"))
	for side in [-1.,1.]:
		var aim=Vector3(side,.06,.13).normalized()
		var eye=Vector3(.042*side,.066,.138) if macaw else Vector3(.029*side,.056,.162)
		if macaw:
			rod(eye-aim*.008,eye+aim*.001,.024,.021,Color("fff2cc"),10)
		rod(eye-aim*.003,eye+aim*.004,.009,.007,Color("da8135") if macaw else Color("cb9942"),8)
		rod(eye+aim*.003,eye+aim*.005,.006,.0056,Color("131a24"),8)

# Fine trailing vanes with a soft ridge. The shafts overlap at the roots,
# separate at the tips, and sweep aft by different amounts along the hand.
func vane(a,b,width,curve,base,tip):
	var axis=a.direction_to(b)
	var across=Vector3(axis.z,.0,-axis.x).normalized()
	var n=vertices.size()
	for i in 4:
		var t=[.0,.38,.78,1.][i]
		var radius=width*[.36,1.,.72,.085][i]
		var centre=a.lerp(b,t)+Vector3.UP*(curve*sin(t*PI))
		var ink=base.lerp(tip,smoothstep(.39,1.,t))
		for j in [-1.,.0,1.]:
			var normal=Vector3.UP+across*j*.29-axis*(curve*PI*cos(t*PI)/maxf(.04,a.distance_to(b)))
			point(centre+across*radius*j-Vector3.UP*radius*absf(j)*.23,normal,ink.darkened(.077*absf(j)))
		if i:
			var m=n+i*3
			quad(m-3,m-2,m+1,m)
			quad(m-2,m-1,m+2,m+1)

func wing(side):
	part=1.
	dye=1. if macaw else .0
	# Span, leading edge, trailing edge and unloaded shoulder rise.
	var rows=[Vector4(.028,.05,-.077,.018),Vector4(.075,.067,-.093,.025),
		Vector4(.126,.071,-.107,.032),Vector4(.169,.067,-.116,.034),
		Vector4(.213,.049,-.114,.029),Vector4(.257,.017,-.097,.022),
		Vector4(.301,-.035,-.086,.014),Vector4(.326,-.068,-.078,.009)]
	if !macaw:
		rows=[Vector4(.033,.048,-.066,.022),Vector4(.093,.049,-.083,.028),
			Vector4(.164,.069,-.088,.036),Vector4(.224,.083,-.078,.038),
			Vector4(.279,.065,-.076,.027),Vector4(.347,.021,-.08,.011),
			Vector4(.395,-.03,-.076,-.001),Vector4(.435,-.07,-.079,-.014)]
	var start=vertices.size()
	for i in rows.size():
		var row=rows[i]
		for j in 8:
			var a=j*TAU/8.
			var chord=(1.-cos(a))*.5
			var depth=(row.y-row.z)
			var camber=depth*(.054*sin(chord*PI)+.084*sin(a))
			var v=Vector3(side*row.x,row.w+camber,lerpf(row.y,row.z,chord))
			var n=Vector3(.026*side,sin(a),.18*cos(a))
			var coat=Color("dae1e2") if j>4 else Color("9bafc3")
			if macaw:
				coat=Color("e12929").lerp(Color("ffbc18"),smoothstep(.096,.192,row.x+chord*.066))
				coat=coat.lerp(Color("1679cc"),smoothstep(.197,.257,row.x+chord*.033))
				if j>4:coat=coat.lerp(Color("ed6521"),.39)
			else:
				coat=coat.lerp(Color("212d40"),smoothstep(.312,.386,row.x+chord*.022))
				if i>5 and j<2:coat=coat.lerp(Color("f9fcff"),.82)
			point(v,n,coat)
		if i:
			for j in 8:
				var p=start+(i-1)*8+j
				var k=start+(i-1)*8+(j+1)%8
				quad(p,k,k+8,p+8)
	# Short scalloped secondaries, then the narrow long primaries.
	for j in 11:
		var f=j*.1
		var span=(.039+.172*f) if macaw else (.044+.232*f)
		var rear=(.1+.055*sin(f*2.7)) if macaw else (.097+.031*sin(f*2.6))
		var root=Vector3(side*span,.018+.017*sin(f*2.9),.012)
		var tip=Vector3(side*(span+.019),.008+.012*f,-rear)
		var base=Color("ffb619") if macaw else Color("b0c1d5")
		var end=Color("174bab") if macaw else Color("f5f4ec")
		vane(root,tip,.016 if macaw else .02,.009,base,end)
	for j in 8:
		var f=j/7.
		var root=Vector3(.197*side,.025,.02) if macaw else Vector3(.261*side,.025,.031)
		root+=Vector3(.07*f*side,-.014*f,-.035*f)
		var tip=Vector3(side*(.241+.127*f),.011-.03*f,-.161+.06*f*f) if macaw else Vector3(side*(.296+.169*f),.009-.039*f,-.122+.036*f*f)
		var base=Color("155fbd") if macaw else Color("536580")
		var end=Color("132e72") if macaw else (Color("f7f6ec") if j in [5,7] else Color("202a39"))
		vane(root,tip,.019 if macaw else .021,.008,base,end)

func tail():
	part=2.
	dye=1. if macaw else .0
	for j in range(-3,4):
		var root=Vector3(.007*j,.01,-.085)
		var tip=Vector3(.017*j,.018-.002*j*j,-.321+.043*abs(j)) if macaw else Vector3(.022*j,.02-.001*j*j,-.235+.003*j*j)
		var red=Color("ce1936") if abs(j)<2 else Color("195cbd")
		vane(root,tip,.017 if macaw else .019,.008,red if macaw else Color("b4c8d3"),Color("1e3982") if macaw else Color("fff9ed"))

func foot(side):
	part=3.
	dye=.0
	var a=Vector3(.019*side,-.033,-.027)
	var b=Vector3(.021*side,-.052,-.079)
	var c=Color("514448") if macaw else Color("e89249")
	rod(a,b,.006,.0044,c,5)
	for j in [-1,1]:
		rod(b,Vector3(.022*side+j*.006,-.048,-.104),.0035,.0012,c,4)
