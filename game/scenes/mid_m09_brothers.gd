extends RefCounted
# A stone over the clouds, a man under it tying something, and seven winters of
# distance. The lens comes down out of the sky for it and goes back up when the
# two have crossed it.
const S=preload("res://stagecraft.gd")
const K=preload("res://stagecraft_b.gd")
const B=preload("res://broll.gd")
const V=preload("res://shots_sf.gd")
const Lamps=preload("res://scenes/mid_m09_lamps.gd")
const STILLS=[1.5,4.,6.,8.,10.,12.,13.8,15.,17.,18.5,20.,22.5]
const GAP=.048
const ASIDE=.05
static func run(c):
	var w=c.w
	K.poses(c)
	c.poses.clasp={"spine":.1,"head":.12,"turn":.25}
	var p:Vector2=c.meadow(w.CROWN+Vector2(5,-3),2.8,9.)
	K.hold(c,p,10.)
	Lamps.no_statue(c,p,14.)
	Lamps.no_song(c)
	# The ring of the mission and the light over it are signs of the game.
	K.lift_gate(c,p,18.)
	c.light("gold",0,{"night":.16,"sunset":.8,"exposure":.98})
	c.light("gold",18.,{"night":.0,"sunset":.62,"exposure":1.})
	c.music("m_still_hope",.7,.8)
	K.air0(c,"amb_gorge2",.12)
	c.fill(.7)
	c.hand(.15)
	var yaw=c.open_yaw(p,.4,12.,9.)
	var right=S.right_of(yaw)
	var into=S.into(yaw)
	S.Ground.green(c,[[p-right*1.8,p+right*7.5-into*.5,1.25],[p,p+into*1.5-right*.5,1.4]])
	c.prop("oracle",p+into*1.5-right*.5,1.95,yaw)
	var step=p+into*.42-right*.5
	Lamps.worn(S.step_plank(c,step,yaw,1.6))
	var tam=c.actor("younger",0,p-right*.5-into*.02,{"face":into,"pose":"hold"})
	var knot=c.give(tam,.24,false)
	var joss=c.actor("brother",0,p+right*7.6-into*.5,{"face":-right})
	# He is not there yet: the first picture has one man in it.
	joss.set_visible(false)
	S.stars(c)
	c.look(tam,p+into*1.2)

	# 1. Out of the sky: a hill in a sea of gold mist, a stone on it, one man.
	var fog=K.mist(c,p,w.altitude(p)-.9,Color(1.,.84,.62),.42)
	V.gulls(c,p,into,3.,5.2,3,3.4)
	c.focus(null,0,.0)
	await c.cam({"p":p,"h":.7,"yaw":yaw+1.15,"pitch":46.,"d":27.,"fov":34.,"side":.0},{"yaw":yaw+.45,"pitch":16.,"d":15.5,"h":1.2},4.4,"out")

	# 2. Somebody comes up through the grass. It will be about supper.
	joss.set_visible(true)
	c.walk(joss,p+right*4.9-into*.4,false,.5)
	V.later(c,1.5,func():c.say("b9_1"))
	# The lens starts past the rocks in the grass, they stood blurred under him.
	var low=V.see(c,p+right*4.9-into*8.9,1.2,p+right*5.0,.55)
	B.foreground(c,"fern",1.,{"shot":low,"dist":1.7,"angle":.42,"tall":.6,"hands":B.hands(c)})
	c.cam(low,V.see(c,p+right*1.6-into*9.4,1.8,p+right*3.4,.6),4.3,"linear")
	c.focus(joss,0,.05)
	await c.wait(4.2)

	# 3. The whole distance in one picture. He puts the lamp down first.
	V.later(c,.2,func():
		c.pose(tam,"kneel",.7)
		await c.wait(.65)
		set_down(c,tam,knot,step+right*.28-into*.03,.13)
		await c.wait(.45)
		c.pose(tam,"stand",.7)
		await c.wait(.5)
		c.look(tam,joss)
		c.face(tam,right))
	c.cam({"p":p+right*2.2,"h":.75,"yaw":yaw-.42,"pitch":7.,"d":14.5,"fov":34.,"side":.0},{"yaw":yaw+.14,"pitch":13.,"d":12.},4.6,"linear")
	c.focus(p+right*2.2,0,.0)
	await c.wait(4.5)

	# 4. The last ten steps, very fast, and the music with them.
	c.music("m_mid_brothers",1.,.5)
	var meet=p+right*2.2-into*.16
	hold(c,tam,joss,meet,(right-into*.28).normalized())
	c.cam({"p":meet,"h":.6,"yaw":yaw+1.25,"pitch":10.,"d":11.,"fov":32.},{"yaw":yaw+.62,"pitch":15.,"d":9.5},4.8,"linear")
	c.focus(meet,0,.0)
	await c.until(func():return tam.p.distance_to(joss.p)<.3,3.)
	await c.until(func():return c.t>=c.move.t0+4.3,5.)

	# 5. And up: the mist goes, the valley is there, the birds are back. The first thing
	# he finds to say, into his brother's shoulder, and that is the end of it.
	V.later(c,1.5,func():c.say("b9_2"))
	S.Cloud.put(fog,"thick",.42)
	S.ramp_value(c,4.,func(k):S.Cloud.put(fog,"thick",lerpf(.42,.05,k)))
	V.gulls(c,p,into,7.,7.,5,4.6,true)
	c.focus(null,0,.0)
	await c.cam({"p":meet,"h":1.1,"yaw":yaw-.25,"pitch":14.,"d":10.5,"fov":34.},{"yaw":yaw-1.15,"pitch":37.,"d":24.,"h":.9},4.8,"in")

# The lamp goes from the hands to the wood in one short way, never by itself.
static func set_down(c,who,row:Dictionary,to:Vector2,h:float,secs:float=.35):
	var up:Vector3=who.node.basis.y.normalized()
	var from:Vector3=who.hand_point()+up*(.19*row.size)+who.node.basis.z.normalized()*.035
	var goal:Vector3=c.w.spot(to,h+.23*row.size)
	row.spin=who.yaw
	row.at=from
	row.p=to
	row.erase("who")
	var t0=c.t
	while c.running() and c.t<t0+secs:
		row.at=from.lerp(goal,c.eased("inout",(c.t-t0)/secs))
		await c.beat
	row.at=goal

# They run into each other's arms: chest to chest, each head beside the other's,
# and both hands round the other's ribs, the left one over his arm, the right under.
static func hold(c,a,b,mid:Vector2,dir:Vector2):
	var side=Vector2(-dir.y,dir.x)
	Lamps.dash(c,a,mid-dir*GAP+side*ASIDE,Lamps.RUN)
	Lamps.dash(c,b,mid+dir*GAP-side*ASIDE,Lamps.RUN)
	await c.until(func():return a.p.distance_to(b.p)<.6,8.)
	if c.dead:return
	for pair in [[a,b],[b,a]]:
		var who=pair[0]
		var other=pair[1]
		c.pose(who,"clasp",.7)
		who.reach(point_on(other,Vector3(-.066,.355,.004)),point_on(other,Vector3(.062,.31,-.004)),.8)
	await c.until(func():return !a.moving and !b.moving,4.)
	if c.dead:return
	c.face(a,dir)
	c.face(b,-dir)

# A point on somebody's body, from the feet up, for a man of .299.
static func point_on(who,at:Vector3)->Callable:
	return func():return who.node.global_transform*(at*who.size/.299) if is_instance_valid(who.node) else null
