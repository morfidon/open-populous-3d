extends RefCounted

const Stones=preload("res://stone_book.gd")

# Chart coordinates are metres at the equator. Linear dimensions change,
# never the 0.5 m terrain sample, formation spacing or unit collision radii.
const SEEDS=[412783,763105,207641,586219,941357,353209,825461,194093,628917,476351]
# Hearth, red hearth, West, East, Crown, Reach and crater.
const MARKERS=[
	[Vector2(-24,14),Vector2(23,-15),Vector2(-24,-7),Vector2(18,3),Vector2(-1,-18),Vector2(5,20),Vector2(-40,0)],
	[Vector2(-33,14),Vector2(24,-14),Vector2(-6,-14),Vector2(15,14),Vector2(8,-5),Vector2(2,27),Vector2(-30,-18)],
	[Vector2(-36,13),Vector2(29,-12),Vector2(-19,-16),Vector2(12,13),Vector2(-3,0),Vector2(-16,26),Vector2(31,13)],
	[Vector2(-39,5),Vector2(35,21),Vector2(-13,-6),Vector2(23,8),Vector2(3,-23),Vector2(-19,22),Vector2(-4,7)],
	[Vector2(-37,12),Vector2(30,-16),Vector2(-35,-15),Vector2(30,16),Vector2(10,-10),Vector2(11,12),Vector2(-11,-17)],
	[Vector2(-39,16),Vector2(35,-18),Vector2(-23,-14),Vector2(23,9),Vector2(0,-1),Vector2(0,25),Vector2(2,-28)],
	[Vector2(-39,-5),Vector2(38,10),Vector2(-12,-22),Vector2(18,24),Vector2(5,0),Vector2(23,-16),Vector2(-20,17)],
	[Vector2(-35,19),Vector2(42,-3),Vector2(-29,-14),Vector2(22,12),Vector2(10,27),Vector2(12,-15),Vector2(-9,-28)],
	[Vector2(-39,17),Vector2(39,-17),Vector2(-28,-7),Vector2(27,9),Vector2(1,1),Vector2(1,26),Vector2(1,-23)],
	[Vector2(-42,14),Vector2(41,-12),Vector2(-33,-17),Vector2(31,18),Vector2(-1,0),Vector2(1,-26),Vector2(-4,26)]
]

# White households, in order of the three journeys. Each site stands in
# its own clearing with a route to the hearth even before any spell.
const VILLAGES=[Vector2(-31,-19),Vector2(1,25),Vector2(29,-19)]
# Camp and reinforcement sites occupy the marker slots after the crater.
# A front is always ordered blue, green, red, yellow.
const FRONTS=[
	[Vector2(-14,11),Vector2(-14,-9),Vector2(16,-9),Vector2(16,11)],
	[Vector2(-19,10),Vector2(-19,-10),Vector2(17,-10),Vector2(17,10)]
]
# Each route is [start, finish, half width, bend]. The two banks of the
# strait have no route between them. The sky island has no land approach.
const LANES=[
	# An inlet which opens to the south. The safe walk goes around its head.
	[[0,2,4.2,-2.1],[2,4,3.8,2.1],[4,3,4.3,-1.7],[3,5,4.4,1.3],[4,1,4.6,2.4],[3,1,4.7,-1.8]],
	# A single broken road. Raising it opens the entire far shore.
	[[0,3,3.62,0],[3,5,4.1,-2.4],[3,4,5.3,-2.8],[5,4,3.8,-5.7],[4,2,4.6,1.6],[4,1,4.6,1.4],[3,1,5.3,3.2]],
	# Interlocking valleys with a sheltered building terrace in the south.
	[[0,5,5.2,-1.1],[0,2,4.8,3.6],[0,4,5.3,-2.3],[2,4,4.8,1.8],[5,3,4.9,-1.7],[4,3,5.7,-2.9],[4,1,4.1,4.2],[3,1,4.9,-2.7]],
	# Three branches. The final village has a high pass and a coast road.
	[[0,7,5.6,2.4],[7,2,5.3,-2.3],[0,2,4.7,1.2],[2,4,4.3,2.9],[0,5,5.2,-1.5],[5,8,4.5,-1.4],[8,3,5.2,-2.6],[4,9,4.6,3.1],[3,9,5.4,-3.3],[3,1,5.1,3.3]],
	# Two landmasses, facing ports, a choice of inland route after landing.
	[[0,2,4.7,1.5],[5,4,4.8,1.4],[5,3,5.6,-2.3],[4,1,5.7,2.9],[3,1,4.7,-2.5]],
	# The pass runs behind the mesa. A land force can still march on Red.
	[[0,2,5.7,2.7],[2,1,5.5,6.1],[1,3,4.9,1.8],[3,5,5.1,1.2]],
	# A sheltered valley, a high road and a low road around the crater.
	[[0,2,5.3,3.8],[0,4,4.6,-4.7],[2,5,5.8,2.3],[2,4,5.2,2.4],[4,5,4.7,-2.6],[4,3,5.5,1.6],[3,1,4.6,-2.4],[5,1,5.1,.8]],
	# The diagonal crossing faces a chain of low hills and a tidal beach.
	[[0,2,6.3,4.3],[5,1,6.1,3.8],[5,3,5.7,-2.2],[3,4,5.1,-1.], [3,1,4.9,3.6]],
	# Two gorges fan out into four staging areas around a sheltered bowl.
	[[0,2,6.4,4.3],[1,3,6.1,3.1],[0,7,6.8,-3.1],[2,8,6.2,2.7],[1,9,6.8,-2.9],[3,10,6.2,1.6],[7,5,5.3,-2.8],[10,5,5.3,2.8]],
	# Opposing arcs of high land around one broad equatorial plain.
	[[0,2,7.4,2.7],[1,3,7.8,4.2],[0,7,8.7,-1.9],[2,8,8.4,2.1],[1,9,8.7,-1.9],[3,10,8.5,2.3],[8,5,6.2,2.7],[9,5,6.2,-2.7]]
]

# Coastal shelves and ridge crests. An entry holds x, y, then the
# east-west and north-south radii or, for summits, radius and height.
const SHELVES=[
	[[-30,7,9,11],[-12,-14,12,8],[10,-12,8,8],[14,14,9,8],[-1,22,10,6],[-35,-21,4,5]],
	[[-39,1,8,12],[-26,14,8,8],[-7,12,8,6],[1,-10,11,10],[14,1,15,12],[22,14,9,11],[1,22,8,8]],
	[[-36,1,12,12],[-23,13,14,11],[-10,-10,10,11],[0,8,16,10],[-5,23,11,7],[20,-8,12,10],[23,11,10,9]],
	[[-42,-9,10,9],[-31,-19,10,9],[-26,-7,11,8],[-30,16,9,9],[-9,24,11,8],[1,25,10,9],[15,19,9,8],[-5,-18,8,10],[14,-22,13,8],[29,-19,10,10],[25,-4,9,12],[35,14,8,9]],
	[[-43,-5,9,13],[-36,1,9,9],[-38,19,9,9],[8,0,9,10],[19,15,10,10],[23,-12,13,11],[35,0,9,12],[-18,30,6,4]],
	[[-41,2,11,10],[-26,-9,11,11],[-12,-23,10,8],[16,-22,13,8],[31,-5,10,13],[25,17,9,9],[10,24,12,7],[-14,21,4,4]],
	[[-31,-13,15,11],[-21,-4,14,9],[-7,-18,14,11],[12,-20,13,8],[29,-8,12,11],[2,6,11,13],[11,19,11,9],[34,21,10,8],[-36,20,7,9]],
	[[-43,5,9,13],[-36,-6,9,13],[-38,26,10,7],[21,-16,11,9],[34,-10,12,10],[16,5,9,14],[16,20,7,11],[32,24,7,6],[-19,-25,7,6]],
	[[-36,2,13,15],[-25,12,12,11],[-23,-10,12,12],[27,-10,13,12],[35,-4,12,14],[29,11,12,13],[2,23,12,9],[-10,-23,9,7],[11,-23,8,7]],
	[[-39,-3,15,14],[-27,8,14,12],[-26,-13,12,13],[23,-11,15,13],[39,4,12,14],[26,15,12,12],[-15,-23,13,9],[16,-22,15,9],[-15,25,10,6],[9,24,9,8]]
]
const SUMMITS=[
	[[-31,5,6,1.7],[-14,-18,6,1.8],[10,-11,6,1.3],[16,14,6,1.5],[-5,22,6,1.4]],
	[[-41,4,8,2.7],[-5,12,5,1.1],[11,2,6,2.1],[22,12,6,1.9],[0,-13,6,1.45],[22,-3,6,1.3]],
	[[-37,0,9,3.7],[-24,4,7,2.7],[-12,-8,8,3.1],[-5,23,6,2.1],[3,8,7,2.9],[15,-8,9,3.3],[23,9,7,2.1]],
	[[-44,-9,8,2.7],[-20,-9,7,2.2],[-29,17,6,1.8],[-10,27,6,1.6],[12,21,6,1.9],[-6,-22,7,2.3],[17,-24,8,2.6],[23,-6,7,2.3],[33,11,6,1.6]],
	[[-45,2,8,2.4],[-34,-6,7,1.65],[-39,21,6,1.43],[8,-1,6,1.47],[23,18,6,1.9],[33,0,8,3.05],[21,-16,8,2.78],[-17,29,6,1.4]],
	[[-43,4,7,3.1],[-29,-8,8,2.8],[-11,-22,8,3.1],[15,-21,7,2.6],[34,-6,8,2.9],[18,21,6,1.9],[7,26,5,1.6]],
	[[-31,-16,8,2.6],[-19,-5,7,2.1],[-4,-16,9,3.5],[13,-20,8,3.4],[28,-7,8,3.1],[29,20,6,1.6],[1,12,7,2.1],[-38,22,5,1.9]],
	[[-44,3,8,2.8],[-32,-4,6,2.1],[-39,27,6,1.5],[24,-17,9,3.5],[33,-10,7,2.6],[17,2,7,2.2],[31,24,6,1.5],[-16,-24,7,2.5]],
	[[-39,2,8,3.5],[-28,8,6,2.4],[-23,-17,8,3.6],[29,-11,7,2.6],[36,1,7,3.2],[27,19,8,3.1],[-9,-22,8,3.6],[11,-23,8,3.1]],
	[[-42,-3,9,3.6],[-30,6,7,2.4],[-23,-20,8,3.3],[26,-9,8,2.5],[38,6,9,3.8],[20,20,8,3.1],[-16,24,8,2.9],[10,25,7,3.3],[-12,-23,8,2.6],[13,-23,7,2.9]]
]
const ECOLOGY=[
	[1.04,1.08,0.88,0.36],
	[0.9,1.09,1.15,0.42],
	[1.16,1.01,0.84,-0.32],
	[0.87,1.01,0.9,-0.35],
	[0.91,1.08,1.28,0.6],
	[0.81,0.94,1.27,-0.67],
	[1.23,0.99,0.76,-0.22],
	[0.88,1.09,1.17,0.54],
	[1.12,0.87,0.79,-0.08],
	[0.98,1.04,0.94,0.06]
]

static func profile(index:int)->Dictionary:
	if index<0 or index>=SEEDS.size():return {}
	var p=MARKERS[index]
	var span=176+8*index
	var crossings=[]
	for j in 2:
		var step=(p[2+j]-p[0])*.48
		crossings.append(((p[0]+step)*2.).round()*.5)
	if index==1:crossings[1]=p[0]+Vector2(16,0)
	var chart={
		"voyage":true,"index":index,"span":span,"seed":SEEDS[index],"base":p[0],"red":p[1],
		"gates":[p[2],p[3]],"crown":p[4],"reach":p[5],"vent":p[6],
		"islet":Vector2(-63.-index,-16.-(index%3)*3.),
		"basin":Vector2(span*.5-27.,0),
		"ecology":ECOLOGY[index].duplicate(),
		"bridges":crossings,"channels":[1] if index==1 else [],
		"camps":VILLAGES.duplicate() if index==3 else [p[0]+Vector2(-5.4,1.3),p[2]+Vector2(-5.3,1.2),p[3]+Vector2(4.5,4.7)]
	}
	if index in [4,7]:
		var bearing=p[0].direction_to(p[5])
		chart.cove=p[0]+bearing*11.
		chart.harbour=chart.cove+bearing*1.9
		chart.landing=p[5]-bearing*5.2
	if index>=8:chart.fronts=FRONTS[index-8].duplicate()
	chart.vigils=Stones.rows(index)
	return chart

static func _anchors(w):
	var nodes=MARKERS[w.stage_index].duplicate()
	if w.stage_index==3:nodes.append_array(w.profile.camps)
	if w.profile.has("fronts"):nodes.append_array(w.profile.fronts)
	return nodes

static func build(w):
	var index:int=w.stage_index
	var p=_anchors(w)
	w.heights.fill(Color(-2.2,0,0))
	w.nav.fill_solid_region(w.nav.region,true)
	w.routes.reset()
	for item in SHELVES[index]:
		_shelf(w,Vector2(item[0],item[1]),Vector2(item[2],item[3]))
	_shelf(w,w.ISLET,Vector2(8.35,7.15))
	_shelf(w,w.BASE,Vector2(12.5,11.3))
	_shelf(w,w.RED,Vector2(11.9,10.6))
	for j in range(2,7):
		_shelf(w,p[j],Vector2(8.45,7.22) if j!=6 else Vector2(7.55,7.23))
	for line in LANES[index]:
		_corridor(w,p[line[0]],p[line[1]],line[2],line[3])
	if w.profile.has("fronts"):
		_shelf(w,w.CROWN,Vector2(16.5,13.8) if index==8 else Vector2(27.5,17.4))
		for pos in w.profile.fronts:
			_shelf(w,pos,Vector2(8.46,7.52))
			_corridor(w,pos,w.CROWN,6.6 if index==8 else 8.15,.42)
			_pad(w,pos,6.1,7.7,.98)
		_pad(w,w.CROWN,9.52,13.3,1.12)
	for crest in SUMMITS[index]:
		_summit(w,Vector2(crest[0],crest[1]),crest[2],crest[3])
	_volcano(w)
	_pad(w,w.BASE,6.24,8.52,1.02)
	_pad(w,w.RED,5.95,8.1,.98)
	_pad(w,w.ISLET,4.35,6.11,1.02)
	for j in range(2,6):
		var height=1.38 if j==4 and index<8 else 1.08
		_pad(w,p[j],4.22,5.88,height)
	for site in w.profile.camps:
		if index==3:_pad(w,site,4.92,6.65,1.08)
		else:_pad(w,site,1.13,2.12,1.03)
	# Two plots outside the palisade have room for training buildings.
	_pad(w,w.BASE+Vector2(7.56,1.1),2.28,3.55,.97)
	_pad(w,w.BASE+Vector2(-1.6,-7.41),2.04,3.18,1.08)
	# The peak carries the beacon at the back and the Weather Stone in front.
	if index==5:_solitary(w,w.CROWN+Vector2(0,1.5),true)
	if index==7:_tidal_flat(w)
	if w.profile.has("harbour"):
		var axis=w.BASE.direction_to(w.REACH)
		_beach(w,w.profile.cove,axis)
		_beach(w,w.profile.landing,-axis,-.014)
	for j in w.profile.channels:_ford(w,j)
	# A kneeling stone needs a floor: its whole circle and the people in it stand level.
	for row in Stones.rows(index):
		_pad(w,row.p,3.15,4.75,maxf(.9,w.raw(roundi(row.p.x*2.),roundi(row.p.y*2.))))

# Preserve the silhouettes of the three households, both beaches and
# the battlefield. Small ground cover can still grow around marching feet.
static func clear_plot(chart,p:Vector2,small:bool)->bool:
	if chart.index==3:
		for camp in chart.camps:
			if p.distance_squared_to(camp)<(19.3 if small else 31.4):return true
	if chart.has("harbour"):
		for beach in [chart.cove,chart.landing]:
			if p.distance_squared_to(beach)<(18.5 if small else 28.5):return true
	if small:return false
	if chart.has("fronts"):
		if p.distance_squared_to(chart.crown)<95.:return true
		for flank in chart.fronts:
			if p.distance_squared_to(flank)<35.:return true
			var foot=Geometry2D.get_closest_point_to_segment(p,flank,chart.crown)
			if p.distance_squared_to(foot)<12.96:return true
	for plot in [Vector2(7.56,1.1),Vector2(-1.6,-7.41)]:
		if (p-chart.base).distance_squared_to(plot)<5.:return true
	return false

# A port has to support more than one hull, and the land and water
# cells must satisfy the same navigation rules as an ordinary coast.
# Keep the middle beach shallow. Taper it into the natural headlands.
static func _beach(w,land:Vector2,seaward:Vector2,curve=.033):
	var shore=land+seaward*.4
	var cell=Vector2i((shore*2.).round())
	for y in range(-19,20):
		for x in range(-19,20):
			var at=cell+Vector2i(x,y)
			var p=Vector2(at)*.5
			var along=(p-shore).dot(seaward)
			var across=(p-shore).dot(seaward.orthogonal())
			var ripple=w.noise.get_noise_2d(p.x*.87,p.y*.87)
			var mask=(1.-smoothstep(4.1,7.5,absf(across)))*smoothstep(-4.75,-1.7,along)*(1.-smoothstep(3.,6.5,along))
			if mask<=.0:continue
			var edge=curve*across*across+.1*ripple
			var wet=clampf((edge-along)*.94,-2.14,1.02+.14*ripple)
			w.put(at.x,at.y,lerpf(w.raw(at.x,at.y),wet,mask))

static func _shelf(w,center:Vector2,axes:Vector2):
	var seed_phase=w.stage_index*.71
	var x0=floori((center.x-axes.x-3.)*2.)
	var x1=ceili((center.x+axes.x+3.)*2.)
	var y0=floori((center.y-axes.y-3.)*2.)
	var y1=ceili((center.y+axes.y+3.)*2.)
	for y in range(y0,y1+1):
		for x in range(x0,x1+1):
			var q=Vector2(.5*x,.5*y)
			var local=(q-center)/axes
			var r=local.length()
			if r>1.49:continue
			var n=w.noise.get_noise_2d(q.x,q.y)
			var fine=w.noise.get_noise_2d(q.x*3.13,q.y*3.13)
			var angle=local.angle()
			var coast=.063*sin(angle*3.+seed_phase)+.048*sin(5.*angle+center.x*.42)+.026*cos(8.*angle-center.y*.23)
			var crown=1.05+n*.43+fine*.085+.62*maxf(0.,w.noise.get_noise_2d(.39*q.x,.39*q.y))
			var h=minf((1.+coast-r)*6.38+.96*n+.193*fine,crown)
			if h>w.raw(x,y):w.put(x,y,h)

static func _corridor(w,a:Vector2,b:Vector2,width:float,bend:float):
	var axis=(b-a).normalized()
	var side=axis.orthogonal()
	var length0=a.distance_to(b)
	var pad=Vector2.ONE*(absf(bend)+width+3.)
	var start=Vector2i(((a.min(b)-pad)*2.).floor())
	var end=Vector2i(((a.max(b)+pad)*2.).ceil())
	for y in range(start.y,end.y+1):
		for x in range(start.x,end.x+1):
			var p=Vector2(x,y)*.5
			var along=(p-a).dot(axis)
			if along<.0 or along>length0:continue
			var t=along/length0
			var band=absf((p-a).dot(side)-bend*sin(PI*t))
			if band>width+3.1:continue
			var n=w.noise.get_noise_2d(.77*p.x,.77*p.y)
			var grit=w.noise.get_noise_2d(2.42*p.x,2.42*p.y)
			var shore=width+.45*sin(t*TAU*1.6)+.28*cos(t*TAU*2.7)+.96*n+.18*grit
			var top=1.04+.26*n+.15*grit+.18*sin(PI*t)
			var h=minf(top,(shore-band)*.92)
			if h>w.raw(x,y):w.put(x,y,h)

static func _summit(w,center:Vector2,radius:float,height:float):
	var limit=ceili(radius*2.)
	var site=Vector2i((center*2.).round())
	for y in range(-limit,limit+1):
		for x in range(-limit,limit+1):
			var at=site+Vector2i(x,y)
			var v=w.raw(at.x,at.y)
			if v<.23:continue
			var q=Vector2(x,y)*.5
			var n=w.noise.get_noise_2d(at.x*.87,at.y*.87)
			var d=q.length()+.46*n+.3*sin(q.angle()*4.+center.y)
			var gain=(1.-smoothstep(.0,radius,d))*smoothstep(.23,.94,v)
			if gain>.001:w.put(at.x,at.y,v+height*gain*(.96+.12*n))

static func _pad(w,center:Vector2,inner:float,outer:float,h:float):
	var extent=ceili(outer*2.)+1
	var site=Vector2i((center*2.).round())
	for y in range(-extent,extent+1):
		for x in range(-extent,extent+1):
			var at=site+Vector2i(x,y)
			var d=(Vector2(at)*.5-center).length()
			if d>outer:continue
			var value=h+.021*w.noise.get_noise_2d(at.x*.52,at.y*.52)
			w.put(at.x,at.y,lerpf(value,w.raw(at.x,at.y),smoothstep(inner,outer,d)))

static func _volcano(w):
	# The magma surface and rim mesh share the same 2.41m rock bed.
	var v=Vector2i(w.VENT*2.)
	for y in range(-13,14):
		for x in range(-13,14):
			var q=Vector2(x,y)*.5
			var d=q.length()+w.noise.get_noise_2d(x*1.65,y*1.65)*.32
			var top=2.41+smoothstep(1.48,2.95,d)*1.46+w.noise.get_noise_2d(x,y)*.38
			w.put(v.x+x,v.y+y,lerpf(top,w.raw(v.x+x,v.y+y),smoothstep(2.85,6.35,d)))

static func _solitary(w,center:Vector2,mesa:bool):
	var c=Vector2i(center*2.)
	for y in range(-28,29):
		for x in range(-28,29):
			var q=Vector2(x,y)*.5
			var at=c+Vector2i(x,y)
			var n=w.noise.get_noise_2d(at.x*.73,at.y*.73)
			var d=(q/Vector2(1.02,.96)).length()
			if d>13.7:continue
			if mesa:d=maxf(0.,d-2.1)
			var angle=q.angle()
			var strand=.45*sin(angle*5.2)+.32*cos(angle*3.)+.35*n
			var edge=(6.18 if mesa else 7.37)+strand
			var top=1.06+.21*n
			if mesa:top+=2.76*(1.-smoothstep(3.83,6.11,d))
			var h=lerpf(3.81 if mesa else 1.02,minf(top,(edge-d)*(1.36 if mesa else .74)),smoothstep(2.84,4.16,d))
			w.put(at.x,at.y,lerpf(maxf(-2.2,h),w.raw(at.x,at.y),smoothstep(11.25,13.7,d+(2.1 if mesa else 0.))))

static func _tidal_flat(w):
	var center=Vector2i(w.RED*2.)
	for y in range(-25,38):
		for x in range(-29,30):
			var at=center+Vector2i(x,y)
			var dx=x*.5
			var dy=y*.5
			var n=w.noise.get_noise_2d(at.x*.8,at.y*.8)
			# Cut a crescent into the existing shore. Filling the whole
			# sample area would add two square headlands beside the beach.
			var arm=smoothstep(2.4,10.6,absf(dx))
			var rim=6.14+.34*sin(dx*.54)+.44*n+arm*(2.85+.9*sin(dx*.51+1.1))
			var h=clampf((rim-dy)*.84,-2.16,.94+.17*n)
			var influence=(1.-smoothstep(8.3,14.4,absf(dx)))*smoothstep(-12.2,-6.8,dy)*(1.-smoothstep(13.,18.5,dy))
			var prior=w.raw(at.x,at.y)
			w.put(at.x,at.y,lerpf(prior,minf(prior,h),influence))

static func _ford(w,j:int):
	var start=w.BRIDGES[j]
	var axis=(w.GATES[j]-w.BASE).normalized()
	var normal=axis.orthogonal()
	for y in range(-20,21):
		for x in range(-20,21):
			var p=Vector2(x,y)*.5
			var q=Vector2i((start*2.).round())+Vector2i(x,y)
			var along=absf(p.dot(axis))
			var across=absf(p.dot(normal))
			var channel=Vector2(along/2.73,across/8.63).length()
			var bank=(1.-smoothstep(2.2,4.21,across))*smoothstep(2.43,3.65,along)
			bank*=1.-smoothstep(6.11,8.,along)
			var h=maxf(w.raw(q.x,q.y),lerpf(-2.2,1.04,bank))
			w.put(q.x,q.y,minf(h,(channel-1.)*2.1))

static func validate(w)->bool:
	var p=_anchors(w)
	for at in p:
		if !w.passable(at):return false
	for line in LANES[w.stage_index]:
		var crossing=line[0]==0 and (line[1]-2) in w.profile.channels
		var dry=!w.path(p[line[0]],p[line[1]]).is_empty()
		if dry==crossing:return false
	for i in w.profile.channels:
		if w.altitude(w.BRIDGES[i])>=.12:return false
		w.reshape(w.BRIDGES[i],true,w.BASE)
		var edit=w.edits.pop_back()
		for q in edit[1]:w.nav.set_point_solid(Vector2i(q[0],q[1]),q[3]<.13)
		var linked=!w.path(w.BASE,w.GATES[i]).is_empty()
		for q in edit[1]:w.nav.set_point_solid(Vector2i(q[0],q[1]),q[2]<.13)
		if !linked:return false
	if w.profile.has("harbour"):
		if w.altitude(w.profile.harbour)>-.5 or !w.path(w.BASE,w.REACH).is_empty():return false
		if w.path(w.BASE,w.profile.cove).is_empty() or w.path(w.profile.landing,w.REACH).is_empty():return false
	if w.stage_index==5 and !w.path(w.BASE,w.CROWN).is_empty():return false
	if w.stage_index==7 and w.altitude(w.RED+Vector2(.0,7.6))>-.36:return false
	if w.profile.has("fronts"):
		for front in w.profile.fronts:
			if w.path(front,w.CROWN).is_empty():return false
	return true
