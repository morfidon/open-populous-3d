extends RefCounted
# Compact convex chunks with cut ends. Only closed volumes are emitted.
# Geometry is centred about the mass origin. Dimensions are supplied by
# MultiMesh, keeping large collapses to one batch per material and shape.
var surface
var faces=0
var min_area=INF
var low_edge=.0
var hull=[]
var edges={}
func face(a:Vector3,b:Vector3,c:Vector3,tone:float):
	var out=(b-a).cross(c-a)
	# Godot's front face is clockwise. Keep a positive outward normal
	# even on the endcaps and varied profiles of fractured timber.
	if out.dot(a+b+c)<.0:
		face(a,c,b,tone)
		return
	var area=out.length()
	min_area=minf(min_area,area)
	faces+=1
	surface.set_normal(out.normalized())
	surface.set_color(Color(tone,tone,tone))
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(b)
# Curved fronds and leaf clusters have a hollow-free rim with a top,
# underside, stem and endcaps. Normals follow the strip order even across
# concave bends. The contact shell uses the outer ribs of each cluster.
func strip(a:Vector3,b:Vector3,c:Vector3,uv0:Vector2,uv1:Vector2,uv2:Vector2,tone:float):
	var out=(b-a).cross(c-a)
	min_area=minf(min_area,out.length())
	faces+=1
	surface.set_normal(out.normalized())
	surface.set_color(Color(tone,tone,tone))
	surface.set_uv(uv0)
	surface.add_vertex(a)
	surface.set_uv(uv2)
	surface.add_vertex(c)
	surface.set_uv(uv1)
	surface.add_vertex(b)
func stalk(start:Vector3,tip:Vector3,span:float,arch:float,thick:float,angle:float,tone:float,steps:int,wood:bool):
	var along=start.direction_to(tip)
	var axis=Vector3.UP if absf(along.y)<.96 else Vector3.FORWARD
	var lateral=along.cross(axis).normalized().rotated(along,angle)
	var sky=lateral.cross(along).normalized()
	var prev=[]
	var prior=[]
	for k in range(steps+1):
		var t=float(k)/steps
		var bow=sin(PI*t)
		var taper=.19+.81*pow(maxf(.0,bow),.61)
		var mid=start.lerp(tip,t)+sky*bow*arch
		var width=span*taper*(.78+.22*float(k%2))
		if wood:width=span*(1.-.52*t)
		var ring=[]
		var tex=[]
		var depth=thick*(.43+.57*taper) if !wood else width
		var sidelong=.08*width*sin(3.2*k)
		for j in 6:
			var a=j*TAU/6.
			var x=cos(a)
			var curl=-width*.29*absf(x) if !wood else .0
			var point=mid+lateral*(x*width+sidelong)+sky*(sin(a)*depth+curl)
			ring.append(point)
			tex.append(Vector2(-1. if wood else t,x*.5+.5))
			if (k==0 or k==steps or k==steps/2) and j in [0,2,3,5]:hull.append(point)
		for j in 6:
			var n=(j+1)%6
			var tint=tone*(.72 if j>=3 else 1.)
			var hub=mid-sky*width*.15 if !wood else mid
			if k==0:strip(hub,ring[j],ring[n],tex[j],tex[j],tex[n],tint)
			if k==steps:strip(hub,ring[n],ring[j],tex[j],tex[n],tex[j],tint)
			if k>0:
				strip(prev[j],ring[j],prev[n],prior[j],tex[j],prior[n],tint)
				strip(prev[n],ring[j],ring[n],prior[n],tex[j],tex[n],tint)
		prev=ring
		prior=tex
func bloom(kind):
	if kind=="stem":
		# The trunk curves in object space. Its convex support follows the
		# outer bends. Closed cut faces expose the sapwood on both ends.
		stalk(Vector3(.051,-.5,.204),Vector3(-.171,.5,.122),.539,.431,.0,.22,1.,7,true)
	elif kind=="palm":
		stalk(Vector3(.0,-.52,-.318),Vector3(-.052,.5,-.4),.52,.766,.079,.0,.96,16,false)
	else:
		stalk(Vector3(.0,-.53,.0),Vector3(.0,.13,.0),.044,.05,.0,.0,1.,4,true)
		for i in 7:
			var a=Vector3.UP.rotated(Vector3.BACK,1.3-.22*(i%3)).rotated(Vector3.UP,i*2.39)
			var point=a*.557+Vector3.UP*.021
			var start=Vector3(.0,-.33+.051*i,.0)
			var end=point*.51+Vector3.UP*.061
			stalk(start,end,.024,.044,.0,.0,.84,2,true)
			stalk(end*.45,point,.167,.081,.037,.13*cos(i),.86+.13*sin(i*3.1),5,false)
			stalk(end*.8,point.rotated(Vector3.UP,.36)+Vector3.UP*.112,.104,.04,.031,.27*cos(i),.81+.16*sin(i),4,false)
func sample_support():
	var chosen=[]
	for i in 26:
		var y=-.975+1.95*i/25.
		var dir=Vector3(cos(i*2.39996)*sqrt(1.-y*y),y,sin(i*2.39996)*sqrt(1.-y*y))
		var low=INF
		var point=Vector3.ZERO
		for v in hull:
			var d=v.dot(dir)
			if d<low:
				point=v
				low=d
		if point not in chosen:chosen.append(point)
	hull=chosen
# Bent plaster, broken arch stones and straw sheaves use a closed strip
# instead of a box. The two faces follow the same fracture line so a
# split end cannot flicker or reveal the background as it tumbles.
func section(kind):
	var thatch=kind=="thatch"
	var curve=kind=="arch"
	var span=9 if thatch else 6
	var last=[]
	var uv_last=[]
	for i in span+1:
		var t=float(i)/span
		var x=t-.5
		var bulge=4.*t*(1.-t)
		var lower=-.458+.043*cos(4.32*i)
		var upper=.445+.049*sin(3.92*i)
		if thatch:
			lower=-.463+.057*sin(2.71*i)+.029*cos(i*4.44)
			upper=.452+.036*cos(i*4.1)
		var pitch=(.61*bulge-.347) if curve else .0
		var bow=.0 if curve else (.335*bulge-.188 if thatch else .41*bulge-.241)
		if curve:
			lower=lower*.51+pitch
			upper=upper*.58+pitch
		var tip=x*(.49 if thatch else .79 if curve else .922)+.021*sin(1.7*i)
		var toe=x+.014*sin(3.2*i)
		var thick=.428 if curve else .243 if thatch else .279
		var strip0=[
			Vector3(toe,lower,bow-thick),
			Vector3(tip,upper,bow-thick*.74),
			Vector3(tip,upper+.021*sin(3.*i),bow+thick*.88),
			Vector3(toe,lower+.024*cos(i),bow+thick)]
		var uv=[Vector2(t,.0),Vector2(t,1.),Vector2(t,1.),Vector2(t,.0)]
		for point in strip0:hull.append(point)
		if i==0:
			strip(strip0[0],strip0[2],strip0[1],uv[0],uv[2],uv[1],.81)
			strip(strip0[0],strip0[3],strip0[2],uv[0],uv[3],uv[2],.79)
		if i==span:
			strip(strip0[0],strip0[1],strip0[2],uv[0],uv[1],uv[2],.81)
			strip(strip0[0],strip0[2],strip0[3],uv[0],uv[2],uv[3],.79)
		if i:
			for j in 4:
				var k=(j+1)%4
				var tint=[.78,.93,.983,.665][j]*(.961+.039*cos(i*2.71))
				strip(last[j],last[k],strip0[j],uv_last[j],uv_last[k],uv[j],tint)
				strip(last[k],strip0[k],strip0[j],uv_last[k],uv[k],uv[j],tint)
		last=strip0
		uv_last=uv

func make(kind)->ArrayMesh:
	hull=[]
	faces=0
	min_area=INF
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind in ["panel","thatch","arch"]:
		section(kind)
		var bent=surface.commit()
		surface=null
		return bent
	if kind in ["petal","palm","stem"]:
		bloom(kind)
		sample_support()
		var leaf=surface.commit()
		surface=null
		return leaf
	var raw=[]
	var cut=kind in ["plate","panel","rib","shingle"]
	if kind=="deck":
		# Wide rain-darkened outer rim, narrow broken edge around the mast.
		raw=[Vector2(-.166,-.478),Vector2(.095,-.491),Vector2(.493,.241),Vector2(.35,.38),Vector2(.147,.47),Vector2(-.168,.474),Vector2(-.352,.374),Vector2(-.491,.213)]
	elif cut:
		raw=[Vector2(-.43,-.5),Vector2(.37,-.5),Vector2(.5,-.35),Vector2(.5,.41),Vector2(.4,.5),Vector2(-.37,.5),Vector2(-.5,.31),Vector2(-.5,-.36)]
	else:
		for i in 8:raw.append(Vector2.from_angle(i*PI*.25)*.5)
	var lower=[]
	var upper=[]
	var taper={"deck":.976,"plate":.73,"shingle":.34,"panel":.79,"rib":.88}.get(kind,.81)
	var twist=.104 if kind=="log" else .0
	for i in raw.size():
		var p:Vector2=raw[i]
		var tip=p.rotated(twist)
		var lean=.047 if kind in ["palm","panel","log"] else .0
		lower.append(Vector3(p.x,-.483+.034*sin(3.43*i),p.y))
		upper.append(Vector3(tip.x*taper+lean,.462+.043*cos(4.32*i),tip.y*lerpf(1.,taper,.69)))
		hull.append(lower[i])
		hull.append(upper[i])
	for i in raw.size():
		var j=(i+1)%raw.size()
		var tint=1.-.12*(.5+.5*cos(i*7.2))
		face(Vector3(0,-.478,0),lower[j],lower[i],.77)
		face(Vector3(0,.468,0),upper[i],upper[j],.96)
		face(lower[i],upper[i],lower[j],tint)
		face(lower[j],upper[i],upper[j],tint*.95)
	var mesh=surface.commit()
	surface=null
	return mesh
