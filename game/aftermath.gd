extends RefCounted

# The clock belongs to fixed simulation ticks. The atlas and its sample
# cache are derived entirely from a short list of surviving events.
const WIDTH=1024
const HEIGHT=512
const SCALE=4.
# Two overlapping coasts with concurrent storms reached far beyond the
# former 128 stamps. Keep eight spare arrivals while older scars ease out.
const LIMIT=352
const RESERVE=8
const RETIRE=.62
const ROOTS=30
const WINDOW=72.
# Linear filtering happens before the shader clamps the fading stamp.
# Preserve signed offsets including at the frame where the clock wraps.
const EMPTY=Color(-1.,-1.,-1.,-1.)
const GUTTER=.36 # one diagonal texel at four samples per metre
const UPS=Vector4(1./33.,1./74.,1./5.2,1./46.)
const TONE={
	"breaker":Color(1.,.0,.0,.43),"wash":Color(.92,.0,.0,.36),
	"fire":Color(.0,.916,.78,.21),"meteor":Color(.0,1.,1.,.65),
	"lightning":Color(.0,.83,.66,.23),"quake":Color(.0,.36,.25,.96),
	"gale":Color(.0,.071,.0,.82),"collapse":Color(.0,.066,.0,.98),
	"uproot":Color(.0,.19,.0,.95)
}
const KIND={
	"wave":"wash","tsunami":"wash","splash":"wash","water":"wash","surf":"wash",
	"flare":"fire","burn":"fire","torch":"fire","bonfire":"fire","scorch":"fire",
	"caldera":"meteor","fireball":"meteor","firestorm":"meteor","lava":"meteor",
	"tempest":"lightning","shock":"lightning","skyfire":"lightning","zap":"lightning",
	"earthquake":"quake","fault":"quake","rift":"quake","volcano":"meteor",
	"gust":"gale","wind":"gale","dust":"gale","impact":"collapse","soil":"uproot"
}
var w
var west=0
var cycle_width=WIDTH
var half=128.
var repair_edge=90.
var events=[]
var serial=1
var patches={}
var surface:Image
var atlas:ImageTexture
var dirty=false
var rolling={}
var retouch={}
var bound=false
var since=.0
var uploads=0
var samples=0
var last_us=0
var lifetime={}
var future:Image
var staged={}
var preparing=[]
var promote=false
var warm_clock=-1.

func _init(game):
	w=game.world
	var span=w.get("span")
	_chart(float(span) if span!=null else 256.)
	for kind in TONE:lifetime[kind]=duration(kind)

# Match the circumference, retaining the shared 256 x 128 height chart.
# Campaign planets use its center. The image and save schema stay fixed.
func _chart(metres:float):
	cycle_width=roundi(metres*SCALE)
	west=(WIDTH-cycle_width)>>1
	half=metres*.5
	repair_edge=half-38.

static func duration(kind):
	var c:Color=TONE[kind]
	return maxf(maxf(c.r/UPS.x,c.g/UPS.y),maxf(c.b/UPS.z,c.a/UPS.w))

static func scalar(n,lo,hi):
	return (n is float or n is int) and is_finite(n) and n>=lo and n<=hi

static func is_valid(data):
	if !(data is Dictionary):return false
	if data.is_empty():return true
	if !scalar(data.get("phase",.0),.0,WINDOW):return false
	if !(data.get("serial") is int) or data.serial<1:return false
	if !(data.get("events") is Array) or data.events.size()>LIMIT:return false
	var seen={}
	var cooling=0
	for e in data.events:
		if !(e is Dictionary) or !(e.get("id") is int) or e.id<1 or e.id>=data.serial or seen.has(e.id):return false
		seen[e.id]=true
		if !(e.get("kind") is String) or !TONE.has(e.kind):return false
		if !(e.get("p") is Vector2) or !e.p.is_finite() or absf(e.p.x)>128. or absf(e.p.y)>64.:return false
		if !(e.get("dir") is Vector2) or !e.dir.is_finite() or absf(e.dir.length_squared()-1.)>.003:return false
		if !scalar(e.get("radius"),.22,8.) or !scalar(e.get("force"),.04,1.) or !scalar(e.get("age"),.0,100.):return false
		if e.has("cool"):
			cooling+=1
			if cooling>RESERVE or e.kind=="breaker" or !scalar(e.cool,.0,RETIRE):return false
		if e.kind=="breaker":
			if !(e.get("source") is int) or e.source<1:return false
			if !(e.get("lanes") is Array) or e.lanes.size()!=11:return false
			for travel in e.lanes:
				if !scalar(travel,.0,26.):return false
	return true

func pack():
	return {"serial":serial,"events":events.duplicate(true),"phase":since}

func snapshot():
	return pack()

func restore(saved={}):
	if !is_valid(saved):return false
	serial=saved.get("serial",1)
	events=saved.get("events",[]).duplicate(true)
	patches.clear()
	_clear_future()
	rolling.clear()
	retouch.clear()
	since=float(saved.get("phase",.0))
	dirty=!events.is_empty()
	render()
	return true

# Normally a stamp simply adds to the prior maxima. A hard eviction
# requires replacement of its footprint, but never a full planet redraw.
# Near the chart seam, split geometry would need two clips. Rebase then.
func _retouch(old):
	if retouch.has(old.id):return true
	var radius:float=old.radius*1.16+.51
	if old.kind=="breaker" or absf(old.p.x)+radius>repair_edge or retouch.size()>=RESERVE+8:return false
	var center=Vector2i(((old.p+Vector2(128.,64.))*SCALE).floor())
	var margin=ceili(radius*SCALE)
	var r=Rect2i(center-Vector2i.ONE*margin,Vector2i.ONE*(2*margin+1))
	retouch[old.id]=r.intersection(Rect2i(0,0,WIDTH,HEIGHT))
	return true

func _repair():
	var regions=retouch.values()
	for region in regions:surface.fill_rect(region,EMPTY)
	for e in events:
		if e.kind=="breaker":
			# The active front is cached only as a strip. Reconstruct the
			# few texels covered by this repair directly from the lanes.
			for region in regions:
				var patch=_shape(e,.0,region)
				if !patch.is_empty():_stamp(e,patch,e.age-since)
			continue
		if rolling.has(e.id):continue
		var point:Vector2=(e.p+Vector2(128.,64.))*SCALE
		var span:float=(e.radius*1.16+.51)*SCALE+1.
		for region in regions:
			if point.x+span<region.position.x or point.y+span<region.position.y:continue
			if point.x-span>region.end.x or point.y-span>region.end.y:continue
			if !patches.has(e.id):patches[e.id]=_shape(e)
			_stamp(e,patches[e.id],e.age-since)
			break

# A fixed-clock phase keeps filtered boundaries identical after loading.
# Each channel stores its peak plus the delay between the start of this
# window and the event. The shader subtracts the same phase every frame.
func _partial():
	return bound and !events.is_empty() and (!dirty or !rolling.is_empty() or !retouch.is_empty())

func _reset_pending():
	rolling.clear()
	retouch.clear()

func _clear_future():
	future=null
	staged.clear()
	preparing.clear()
	promote=false
	warm_clock=-1.

# Split a large field's clock reset across spare frames. This CPU copy
# is present only near the reset. New stamps still use the live atlas.
# Stamps that change size, start to fade or leave early invalidate it.
func _prepare():
	if since<WINDOW-3.5 or since==warm_clock:return
	if events.size()<160 or events.size()>=LIMIT-RESERVE:return
	warm_clock=since
	if !future:
		future=Image.create_empty(WIDTH,HEIGHT,false,Image.FORMAT_RGBAH)
		future.fill(EMPTY)
		preparing=events.duplicate()
	var budget=1420
	while budget>0 and !preparing.is_empty():
		var e=preparing.pop_back()
		if !patches.has(e.id) or e.has("cool") or e.kind=="breaker":continue
		var age=WINDOW+e.age-since
		if age+.18>=lifetime[e.kind]*e.force:continue
		var points=patches[e.id]
		_stamp(e,points,age,future)
		staged[e.id]=true
		budget-=points.size()

func _value(e):
	var weight=maxf(.0,e.force-e.age/lifetime[e.kind])*e.radius
	if e.has("cool"):weight*=smoothstep(.0,RETIRE,e.cool)
	if e.kind=="breaker" and e.age<=8.6:weight+=18.
	return weight

# Reserve new slots before a hard limit is reached. Existing coats that
# will expire on their own already count. Never hurry a moving breaker.
func _make_room():
	var needed=events.size()-(LIMIT-RESERVE)+1
	var score=INF
	var candidate=null
	for e in events:
		if e.has("cool") or lifetime[e.kind]*e.force-e.age<=RETIRE:
			needed-=1
			if needed<=0:return
			continue
		if e.age<.42 or e.kind=="breaker" or absf(e.p.x)+e.radius*1.16+.51>repair_edge:continue
		var value=_value(e)
		if value<score:
			score=value
			candidate=e
	if candidate!=null:candidate.cool=RETIRE

func _insert(p,kind,radius,heading,force):
	var dir=heading.normalized() if heading.length_squared()>.0001 else Vector2.from_angle(serial*2.399963)
	var e={"id":serial,"kind":kind,"p":p,"dir":dir,"radius":radius,"force":force,"age":.0}
	var partial=_partial()
	if events.size()>=LIMIT:
		# Protect recent breaking waves. Recycle a fading, small disturbed
		# patch before a defining landmark such as the still-hot crater.
		var lowest=INF
		var at=0
		for i in events.size():
			var old=events[i]
			var score=_value(old)
			if score<lowest:
				lowest=score
				at=i
		var victim=events[at]
		if partial:partial=_retouch(victim)
		rolling.erase(victim.id)
		patches.erase(victim.id)
		events.remove_at(at)
	if events.size()>=LIMIT-RESERVE:
		if future:_clear_future()
		_make_room()
	serial+=1
	if partial:rolling[e.id]=[e,.0 if kind=="breaker" else -1.]
	else:_reset_pending()
	events.append(e)
	dirty=true
	return e

func mark(p:Vector2,cause:String,radius=1.,heading=Vector2.ZERO,force=1.):
	var kind=KIND.get(cause,cause)
	if kind=="breaker" or !TONE.has(kind):return false
	if !p.is_finite() or !heading.is_finite() or absf(p.y)>half*.5:return false
	if !is_finite(radius) or !is_finite(force) or radius<=.0 or force<=.0:return false
	p.x=wrapf(p.x,-half,half)
	if kind!="wash" and w.altitude(p)<-.23:return false
	radius=clampf(radius,.22,8.)
	force=clampf(force,.04,1.)
	var count=0
	for e in events:
		if e.kind!=kind:
			# A fresh meteor already includes the heat and soot of the
			# small spot fire it starts at the exact same position.
			if kind=="fire" and e.kind=="meteor" and e.age<=.005 and e.radius>radius*1.10 and e.p==p and e.force>=force:return true
			continue
		count+=1
		var tolerance=maxf(.26,.39*minf(radius,e.radius))
		var delta:Vector2=e.p-p
		if absf(delta.x)>half:delta.x=wrapf(delta.x,-half,half)
		if delta.length_squared()>tolerance*tolerance:continue
		# A sustained impact reheats the same patch. Reusing the shape also
		# avoids circular ripples from overlapping stationary footprints.
		if e.age<=.0 and e.radius>=radius and e.force>=force:return true
		var partial=_partial()
		# Expanding a crater only adds ash and dirt. The moving ember
		# ring dips by at most .213, tested in 0.005 radial intervals.
		# After 1.25 s the old heat has dropped by .240, even allowing
		# for three half-float increments at the end of the fade window.
		if partial and radius>e.radius and !(kind=="meteor" and e.age>=1.25):partial=_retouch(e)
		if future and staged.has(e.id):_clear_future()
		e.age=.0
		e.erase("cool")
		if partial:rolling[e.id]=[e,-1.]
		else:_reset_pending()
		if radius>e.radius or force>e.force:
			e.radius=maxf(radius,e.radius)
			e.force=maxf(force,e.force)
			patches.erase(e.id)
		dirty=true
		return true
	if kind=="uproot" and count>=ROOTS:return false
	_insert(p,kind,radius,heading,force)
	return true

func sweep(z):
	var e
	for item in events:
		if item.kind=="breaker" and item.source==z.token:
			e=item
			break
	if !e:
		var source:Vector2=z.start
		if absf(source.x)>half:source.x=wrapf(source.x,-half,half)
		e=_insert(source,"breaker",clampf(z.r,.22,8.),z.dir,1.)
		e.source=z.token
		e.lanes=[.0,.0,.0,.0,.0,.0,.0,.0,.0,.0,.0]
	var changed=false
	var previous=e.lanes.max()
	for i in 11:
		if z.blocked&(1<<i):continue
		var reach=minf(26.,z.travelled+.44)
		if reach<=e.lanes[i]:continue
		e.lanes[i]=reach
		changed=true
	if changed:
		# Dry from the first wetting. Only the advancing strip changes
		# between uploads. Never repaint the coast behind the crest.
		if !_partial():_reset_pending()
		# The last 1.53 + .39 m cover edge falloff, lane smoothing
		# and the furthest recessed tip of the scalloped outline.
		elif previous>.0 and !rolling.has(e.id):rolling[e.id]=[e,maxf(.0,previous-1.53)]
		patches.erase(e.id)
		dirty=true

func step(dt):
	if events.is_empty():return
	since+=dt
	if since>=WINDOW:
		if future and dt>.16:_clear_future()
		promote=future!=null
		since=fmod(since,WINDOW)
		_reset_pending()
		dirty=true
	for i in range(events.size()-1,-1,-1):
		var e=events[i]
		e.age+=dt
		if e.has("cool"):
			e.cool-=dt
			# One clipped repaint per distinct area even when several fixed
			# steps precede a draw. No extra work during normal matches.
			if _partial() and !_retouch(e):_reset_pending()
			dirty=true
			if e.cool>.0 and e.age<lifetime[e.kind]*e.force:continue
		elif e.age<lifetime[e.kind]*e.force:continue
		if future and staged.has(e.id):_clear_future()
		patches.erase(e.id)
		rolling.erase(e.id)
		events.remove_at(i)
	if events.is_empty():
		if future:_clear_future()
		since=.0
		dirty=false
		retouch.clear()

func _shape(e,front:float=.0,clip:Rect2i=Rect2i()) -> PackedVector4Array:
	var r:float=e.radius
	var dir:Vector2=e.dir
	var side:Vector2=Vector2(-dir.y,dir.x)
	var wave:bool=e.kind=="breaker"
	var wind:bool=e.kind=="gale"
	var lightning:bool=e.kind=="lightning"
	var dirt:bool=e.kind=="uproot" or e.kind=="collapse"
	var meteor:bool=e.kind=="meteor"
	var lanes:Array=e.lanes if wave else []
	# One extra sample around the support stores just its birth time.
	# Without that zero-intensity collar, filtering a newly born mark
	# against untouched black would subtract the clock twice at edges.
	var center:Vector2=e.p
	var a:float=r*1.15
	var b:float=r*1.15
	if wave:
		var len:float=(lanes.max()-front)*.5
		center+=dir*(len+front)
		a=len+.4
		b=r+.25
	var span:Vector2=dir.abs()*(a+GUTTER)+side.abs()*(b+GUTTER)
	var lo:Vector2i=Vector2i(((center-span)*SCALE+Vector2(WIDTH,HEIGHT)*.5).floor())
	var hi:Vector2i=Vector2i(((center+span)*SCALE+Vector2(WIDTH,HEIGHT)*.5).ceil())
	if clip.size.x:
		lo=lo.max(clip.position)
		hi=hi.min(clip.end)
		if lo.x>=hi.x or lo.y>=hi.y:return PackedVector4Array()
	var pts:PackedVector4Array=PackedVector4Array()
	var phase:float=fposmod(e.id*1.674,6.28318530718)
	var inv:float=1./r
	var start:Vector2=e.p
	var level:float=e.force
	var front_limit:float=lanes.max()+.66 if wave else .0
	var rim:float=1.15+GUTTER*inv*(1.39 if dirt else 1.)
	var seam:bool=lo.x<west or hi.x>WIDTH-west
	for y in range(maxi(0,lo.y),mini(HEIGHT,hi.y)):
		var chart_y:float=(y+.5-HEIGHT*.5)/SCALE
		for x in range(lo.x,hi.x):
			var ix:int=west+posmod(x-west,cycle_width) if seam else x
			var q:Vector2=Vector2((x+.5-WIDTH*.5)/SCALE,chart_y)
			var local:Vector2=q-start
			var u:float=local.dot(dir)
			var v:float=local.dot(side)
			var body:float=.0
			var heat:float=.0
			if wave:
				if absf(v)>=r+.23 or u<front-.39:
					if absf(v)<r+.59 and u>front-.75 and u<front_limit:
						pts.append(Vector4(ix,y,.0,.0))
					continue
				var lane:float=v*(5.*inv)+5.
				var j:int=clampi(roundi(lane),0,10)
				var reach:float=lanes[j]
				if reach<=.0 or u>reach+.28:
					if u<front_limit:pts.append(Vector4(ix,y,.0,.0))
					continue
				var next:int=clampi(j+(-1 if lane<j else 1),0,10)
				reach=lerpf(reach,clampf(lanes[next],reach-.75,reach+.06),smoothstep(.0,.56,absf(lane-j))*.53)
				var finger:float=.14*sin(v*4.83+phase)+.093*sin(v*2.57+u*.88)
				var shoulder:float=absf(v)+.15*sin(u*2.11+phase)
				body=(1.-smoothstep(r*.71,r+.21,shoulder))*smoothstep(-.4,.56,u)
				body*=1.-smoothstep(reach-1.11,reach+.17,u+finger)
				body*=.83+.096*sin(v*5.25+u*.718)+.073*cos(v*2.31-u*.46)
				heat=body*(.57+.39*smoothstep(.57,.98,shoulder*inv))
			else:
				var qx:float=u*inv
				var qy:float=v*inv
				var d:float=sqrt(qx*qx+qy*qy*(1.93 if dirt else 1.))
				if d>=1.15:
					if d<=rim:pts.append(Vector4(ix,y,.0,.0))
					continue
				var phi:float=atan2(qy,qx)
				var rough:float=.083*sin(phi*3.+phase)+.057*sin(phi*7.-phase*1.47)
				d+=d*rough
				body=1.-smoothstep(.25,1.02,d)
				heat=1.-smoothstep(.067,.81,d)
				if wind:
					var spiral:float=.5+.5*cos(phi*2.7-d*15.+phase)
					body*=.34+.48*spiral+.16*smoothstep(.12,.34,d)
				elif lightning:
					var spokes:float=smoothstep(.57,.95,cos(phi*6.+d*3.1+phase))
					body*=.61+.39*maxf(spokes,heat)
					heat*=.44+.56*spokes
				elif meteor:
					heat=maxf(heat,.81*(1.-smoothstep(.0,.164,absf(d-.56))))*body
				elif dirt:
					body*=.81+.19*cos(qy*8.46+qx*2.15+phase)
			pts.append(Vector4(ix,y,level*body,level*heat))
	# Shader displacement plus half a filtering cell can sample just
	# beyond a campaign edge. Mirror the same four texels on either
	# side without changing the map scale or the regular game's hot loop.
	if west and (lo.x<west+4 or hi.x>WIDTH-west-4):
		for i in pts.size():
			var point:Vector4=pts[i]
			if point.x<west+4:point.x+=cycle_width
			elif point.x>=WIDTH-west-4:point.x-=cycle_width
			else:continue
			pts.append(point)
	return pts

func _stamp(e,points:PackedVector4Array,age:float,destination:Image=null):
	var image:Image=surface if destination==null else destination
	var col:Color=TONE[e.kind]
	if e.has("cool"):col*=smoothstep(.0,RETIRE,e.cool)
	# Draw cadence cannot shift a half-float tie across a rounded tick.
	var drop:Vector4=UPS*snappedf(age,.000001)
	# An event cannot contribute through a colour channel it lacks.
	if col.r==.0:drop.x=1.
	if col.g==.0:drop.y=1.
	if col.b==.0:drop.z=1.
	var water:bool=e.kind=="breaker"
	for v:Vector4 in points:
		var c:Color=image.get_pixel(int(v.x),int(v.y))
		c.r=maxf(c.r,v.z*col.r-drop.x)
		c.g=maxf(c.g,v.z*col.g-drop.y)
		var ember:float=v.w*col.b-drop.z
		# Only heat can exceed eight in a full window. In the 8..16
		# range fp16 increments are 1/128. Round rather than truncate.
		if ember>=8.:ember=roundf(ember*128.)*(1./128.)
		c.b=maxf(c.b,ember)
		c.a=maxf(c.a,(v.w if water else v.z)*col.a-drop.w)
		image.set_pixel(int(v.x),int(v.y),c)
	if !destination:samples+=points.size()

func _bake():
	var begin=Time.get_ticks_usec()
	samples=0
	if rolling.is_empty() and retouch.is_empty():
		if promote:surface=future
		else:
			if !surface:surface=Image.create_empty(WIDTH,HEIGHT,false,Image.FORMAT_RGBAH)
			surface.fill(EMPTY)
		for e in events:
			if promote and staged.has(e.id):continue
			if !patches.has(e.id):patches[e.id]=_shape(e)
			_stamp(e,patches[e.id],e.age-since)
		if promote:_clear_future()
	else:
		if !retouch.is_empty():_repair()
		for item in rolling.values():
			var e=item[0]
			if item[1]<.0:
				if !patches.has(e.id):patches[e.id]=_shape(e)
				_stamp(e,patches[e.id],e.age-since)
			else:_stamp(e,_shape(e,item[1]),e.age-since)
		rolling.clear()
	retouch.clear()
	if atlas:atlas.update(surface)
	else:
		atlas=ImageTexture.create_from_image(surface)
		w.sea_mat.set_shader_parameter("aftermath_map",atlas)
	uploads+=1
	dirty=false
	last_us=Time.get_ticks_usec()-begin

func render(tail=.0):
	if events.is_empty():
		if bound:w.sea_mat.set_shader_parameter("aftermath_live",false)
		bound=false
		return
	if dirty:_bake()
	else:_prepare()
	if !bound:
		w.sea_mat.set_shader_parameter("aftermath_live",true)
		bound=true
	w.sea_mat.set_shader_parameter("aftermath_fade",UPS*(since+tail))
