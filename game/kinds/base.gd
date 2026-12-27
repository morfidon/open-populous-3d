extends RefCounted

# One objective kind of the campaign. A file kinds/<kind>.gd is picked up by
# name from TASKS, so missions can add kinds without touching voyage.gd.
# Rules live in step() and done() on fixed ticks and keep all their facts in
# mission.state (count lost timer flag marks sub aux). Pictures live in
# render() and are rebuilt from that state after a load.
const HZ=40
var owner_ref
var v:
	get:return owner_ref.get_ref()
var g
var w
var nodes=[]

func _init(mission):
	owner_ref=weakref(mission)
	g=mission.g
	w=g.world

func s():return v.state
func task():return v.task_row()
func site():return v.destination()
func age():return v.state.clock-v.state.phase_at

# Once, when the beat begins.
func enter():pass
# Once per scene object, after enter() and after every load.
func wake():pass
func step():pass
func done():return false
# Once, when the beat is complete.
func leave():pass

func target():return site()
func hint():return ""
func headline():return ""
func progress():return ""
func ratio():return 0.
func banner():return ""
func working():return false
# True: no card, no marker, no progress. The player is meant to look up.
func silent():return false
# Places on the field that call to be noticed: [{p,h}].
func calls():return []
# A left click on the field. Return true to keep it.
func click(_screen,_p):return false
# {"id","label","on"} for one button under the story banner, or {}.
func button():return {}
func press():pass
# A paid power has landed.
func power(_id,_p):pass
# This scene asks for a power on the ground right here: Keepout.NEAR lets it
# through close to a key place, ALL when the land will stay as it is.
const Keepout=preload("res://keepout.gd")
func wants(_id,_p):return 0
# Places where no power may move the ground while this beat runs.
func keeps():return s().marks.filter(func(m):return m.done==0).map(func(m):return m.p)
func render(_dt):pass

func close():
	for n in nodes:
		if is_instance_valid(n):n.queue_free()
	nodes.clear()

func aux(key,start=0):return v.state.aux.get(key,start)

func near(p,r):
	var found=[]
	for u in g.units:
		if !u.team and u.role!="echo" and !u.get("mustered",false) and v.eligible(u) and u.p.distance_squared_to(p)<r*r:found.append(u)
	return found

func foes(p,r):
	var n=0
	for u in g.units:
		if u.team and u.hp>.0 and !u.trance and !u.ragdoll and u.p.distance_squared_to(p)<r*r:n+=1
	return n
