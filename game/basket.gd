extends RefCounted

# Archers shoot from the basket of a balloon. Height is range: half as far
# again as on the ground while the basket hangs in the air. The arrow, its
# harm, its sound and the rhythm are the ones of every other archer.
# Guardians, priests and everybody else only ride along. Rival balloons
# carry their people and do not shoot, so no mission got harder by this.
#
# A clock per passenger lives in the record of the craft ("bow"), and so does
# the target the player pointed at ("mark"), so both are in every save. A save
# from before has neither and starts with fresh ones.
const RANGE=1.5           # times the reach of an archer on the ground
const ALOFT=.8            # metres under the basket that count as height
const DRAW=.575           # the string is let go here, see bow_clips.gd
const POSE=.938
const SCAN=.31            # seconds between two looks round, never every tick
const KINDS=["unit","craft","tower","site","wolf","hearth"]
var g
var w
var fired=0

func _init(game):
	g=game
	w=g.world

static func archer(u):
	return u!=null and u.role=="slinger" and u.hp>.0

# The reach of a passenger. combat.gd asks this for everybody aboard.
static func reach(c,base:float,ground:float)->float:
	return base*RANGE if c.air and c.alt-ground>ALOFT else base

func reach_of(c)->float:
	return reach(c,g.combat.REACH.slinger,maxf(.0,w.altitude(c.p)))

func crew(c):
	var list=[]
	if !c.air:return list
	for id in c.passengers:
		var u=g.by_id(id)
		if archer(u):list.append(u)
	return list

# Where the feet of a seat are, and which way that seat looks. Only the clock
# of the simulation decides, never the picture of the swinging basket.
# Archers stand on a step, or the rim would hide the bow.
static func seat(slot:int,bow=false)->Vector3:
	return Vector3(.153 if slot%2 else -.153,.315 if bow else .197,.082 if slot%2 else -.082)

static func outlook(c,slot:int)->float:
	return wrapf(c.heading+PI*.5+(.105 if slot%2 else -.105),-PI,PI)

func foot(c,slot:int)->Vector3:
	var up=w.up(c.p)
	return up*(w.R+c.alt)+w.frame(c.p).rotated(up,c.heading)*seat(slot,true)

func clock(c,u):
	if !(c.get("bow") is Dictionary):c.bow={}
	var row=c.bow.get(u.id)
	if !(row is Dictionary) or !row.has_all(["cool","draw","pose","scan"]):
		row={"cool":.4+.05*(u.id%5),"draw":.0,"pose":.0,"scan":.0}
		c.bow[u.id]=row
	return row

# Does this passenger have a shot in hand? Then nobody else moves the figure.
func busy(c,u)->bool:
	var rows=c.get("bow")
	return rows is Dictionary and rows.has(u.id) and rows[u.id].pose>.0

func leave(c,u):
	if c.get("bow") is Dictionary and c.bow.erase(u.id):
		if is_instance_valid(u.get("grip")) and u.grip.has_method("release_arrow"):u.grip.release_arrow()
		u.target=-1
		u.foe=0

# --- the target the player pointed at -------------------------------------------
func mark(c):
	var row=c.get("mark")
	if !(row is Array) or row.size()!=2 or !(row[0] in KINDS) or !(row[1] is int):return null
	var o=g.combat.resolve(row[0],row[1])
	return null if o==null or o.team==c.team or (row[0]=="unit" and (o.untouchable or o.veil)) else o

func in_reach(c,o,kind,slack=.0)->bool:
	return c.p.distance_to(o.p)<=reach_of(c)+g.combat.gap(o,kind)+slack

# --- one passenger ----------------------------------------------------------------
func step(c,dt):
	if c.team or !c.air:return
	for id in c.passengers:
		var u=g.by_id(id)
		if archer(u):_man(c,u,dt)

func _man(c,u,dt):
	var row=clock(c,u)
	row.cool=maxf(.0,row.cool-dt)
	row.pose=maxf(.0,row.pose-dt)
	var home=outlook(c,u.ferry_slot)
	var high=c.alt-maxf(.0,w.altitude(c.p))>ALOFT
	var ready=u.ride>=1. and u.stun<=.0 and high and c.phase in ["idle","moving"]
	if u.grip.carried==high:u.grip.carried=!high
	if u.ride<1.:u.yaw=home
	if !ready:
		if row.draw>.0:_drop(u,row)
		u.yaw=rotate_toward(u.yaw,home,dt*4.)
		return
	if row.draw>.0:
		var o=g.combat.resolve(u.action_type,u.target)
		if o==null or o.team==u.team or !in_reach(c,o,u.action_type,.5):
			_drop(u,row)
			return
		u.yaw=rotate_toward(u.yaw,g.combat.facing(u,o),dt*7.)
		row.draw-=dt
		if row.draw<=.00001:
			row.draw=.0
			loose(u,foot(c,u.ferry_slot),o,u.action_type)
			u.target=-1
		return
	row.scan-=dt
	if row.scan<=.0:
		row.scan=SCAN+.013*(u.id%7)
		_look(c,u)
	var foe=g.combat.resolve(u.foe_type,u.foe) if u.foe else null
	if foe==null or foe.team==u.team or !in_reach(c,foe,u.foe_type):
		if row.pose<=.0:u.yaw=rotate_toward(u.yaw,home,dt*2.2)
		return
	var aim=g.combat.facing(u,foe)
	u.yaw=rotate_toward(u.yaw,aim,dt*6.)
	if row.cool<=.0 and row.pose<=.0 and absf(angle_difference(u.yaw,aim))<.24:_draw(c,u,row,foe)

func _look(c,u):
	var o=mark(c)
	if o!=null and in_reach(c,o,c.mark[0]):
		u.foe_type=c.mark[0]
		u.foe=c.mark[1]
		return
	u.foe_type="unit"
	u.foe=g.combat.find_unit(u)
	if !u.foe:g.combat.pick_other(u)

func _drop(u,row):
	row.draw=.0
	row.pose=.0
	u.target=-1
	u.grip.release_arrow()

func _draw(c,u,row,o):
	g.mixbus.battle(u,u.p)
	row.cool=g.combat.DELAY.slinger
	row.draw=DRAW
	row.pose=POSE
	u.action_type=u.foe_type
	u.target=o.id if o.has("id") else u.foe
	nock(u,foot(c,u.ferry_slot),o,u.action_type)
	u.reveal=2.3
	u.veil=false

# --- the shot itself. Any basket can use these two: they only want to know
# where the feet are and which way (u.yaw) the archer looks. ------------------------
func nock(u,feet:Vector3,o,kind):
	var arrows=g.combat.arrows
	var from=feet+w.up(w.coords(feet))*.42
	var to=arrows.lead(from,o,kind,arrows.ARROW_SPEED,.386)
	u.bow_slot=g.craft.solve.choose(arrows.angle(from,to,"arrow"))
	u.attack_anim="loose"+str(u.bow_slot)
	u.grip.released=false
	u.grip.tip_pitch=g.craft.solve.BINS[u.bow_slot]
	u.anim.play(g.combat.bow_pose(u),.107)

func loose(u,feet:Vector3,o,kind):
	var arrows=g.combat.arrows
	var p=w.coords(feet)
	var from=feet+arrows.muzzle_local(w.frame(p).rotated(w.up(p),u.yaw),u.bow_slot,.299)
	var to=arrows.lead(from,o,kind,arrows.ARROW_SPEED)
	u.grip.release_arrow()
	g.mixbus.spot("launch",p,.42,.19,u.id)
	arrows.flight(from,to,arrows.loft(from,to,"arrow"),arrows.ARROW_SPEED,kind,o.id if o.has("id") else 1,"arrow",g.combat.HITS.slinger,u.team,u.id,g.FIRE if u.team else Color("609dff"))
	g.combat.recoil(u,o)
	fired+=1
