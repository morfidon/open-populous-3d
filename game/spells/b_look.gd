extends RefCounted
# One performance of one rite. t is seconds since it was cast.
var s
var g
var w
var z
var t0=.0
var total=12.
var ended=false
var loose=false # may retire on its own clock even if nobody called finish
var dark=.0
var cloudy=.0
var nodes=[]
var timed=[]
# Heavy lists are laid out one per frame, so a cast never costs a frame.
var queued=[]
# What can't be seen any more is not drawn: spent cards, dark lamps, faded ground.
var spent=[]
var lamps=[]
var soils=[]

func build():pass
func play(_t):pass
func pulse(_n,_p,_h):pass

func own(o,clocked=true):
	nodes.append(o)
	if clocked:timed.append(o.material_override)
	if o is OmniLight3D:lamps.append(o)
	elif o.has_meta("spent"):spent.append(o)
	elif o.has_meta("soil"):soils.append(o)
	return o

func frame(t):
	if !queued.is_empty():queued.pop_front().call()
	var dusk0=g.climate.state.x
	for m in timed:
		m.set_shader_parameter("now",t)
		m.set_shader_parameter("night",dusk0)
	play(t)
	rest(t)

func rest(t):
	for o in lamps:o.visible=o.light_energy>.003
	for i in range(spent.size()-1,-1,-1):
		if t<=spent[i].get_meta("spent"):continue
		spent[i].visible=false
	for o in soils:
		var gain=o.material_override.get_shader_parameter("gain")
		o.visible=gain==null or gain>.003

func finish():
	ended=true
	total=minf(total,g.elapsed-t0+tail())

func tail()->float:return 60.

func free_all():
	for o in nodes:
		if is_instance_valid(o):
			o.visible=false
			o.queue_free()
	nodes.clear()
	spent.clear()
	lamps.clear()
	soils.clear()
	timed.clear()

func r(a,b)->float:return s.rng.randf_range(a,b)
func ring(p,d)->Vector2:return p+Vector2.from_angle(s.rng.randf()*TAU)*d
