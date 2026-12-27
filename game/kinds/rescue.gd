extends "res://kinds/base.gd"

# A child on a rock in the narrows, and a road that won't last. Whoever
# reaches her first leads her home. If the sea is quicker, the ferryman is
# there: nobody is ever lost, but he arrives with her, not you.
const REACH=1.7
const AFTER=10

func girl():
	return g.by_id(s().small[0]) if !s().small.is_empty() else null

func rock():return s().marks[0].p if !s().marks.is_empty() else site()

func enter():
	s().timer=0
	s().marks.clear()
	s().small.clear()
	s().aux.erase("ferried")
	s().aux.erase("carrier")
	var p=v.girl_spot()
	if p==null:return
	s().marks.append({"id":"rock","p":p,"at":0,"done":0})
	var u=v.guest(p,true)
	if u:u.stun=0.

func calls():
	var u=girl()
	return [{"p":u.p,"h":1.15}] if u and !held() and !ferried() else []

# The one warm thing out there is the lamp she was given to hold.
func render(_dt):
	if nodes.is_empty():
		var lamp=OmniLight3D.new()
		lamp.light_color=Color("ffb35a")
		lamp.omni_range=3.6
		lamp.shadow_enabled=false
		g.board.add_child(lamp)
		nodes.append(lamp)
	var u=girl()
	nodes[0].visible=u!=null and !ferried()
	if u:
		nodes[0].position=w.up(u.p)*(w.R+w.altitude(u.p)+.62)
		nodes[0].light_energy=2.1+.25*sin(g.elapsed*9.)+.15*sin(g.elapsed*17.)

func secs():return int(task().secs)
func left():return maxi(0,secs()-s().timer/HZ)
func ferried():return aux("ferried")>0

func step():
	var u=girl()
	if !u or u.team:
		if s().clock%HZ==0:
			s().small.clear()
			v.guest(rock(),true)
		return
	if ferried():
		if s().clock-aux("ferried")==AFTER*HZ:
			var shore=w.nearest(g.BASE+g.BASE.direction_to(w.BRIDGES[1])*4.4,8)
			if shore!=null:
				u.p=shore
				u.goal=shore
				u.anchor=shore
				g.place_unit(u)
		return
	s().timer+=1
	var t=s().timer
	if t%HZ==0 and t/HZ==secs()-20:v.tale.event("wet")
	u.hp=u.max
	if t%4==0:_follow(u)
	if t>=secs()*HZ:
		if u.p.distance_to(w.BRIDGES[1])<9. or !w.reachable(u.p,g.BASE):
			s().aux.ferried=s().clock
			g.combat.unpin(u)
			u.route=PackedVector2Array()
			u.index=0
			# Out of the water at once. She is in his boat until it lands.
			u.p=w.nearest(g.BASE+g.BASE.direction_to(w.BRIDGES[1])*4.4,8)
			u.goal=u.p
			g.place_unit(u)
		v.tale.sink()

func _follow(u):
	var lead=g.by_id(aux("carrier")) if aux("carrier")>0 else null
	if !lead or lead.team or lead.hp<=.0 or lead.p.distance_to(u.p)>7.:
		s().aux.carrier=0
		lead=null
		var d=REACH if s().marks[0].done==0 else 3.4
		for a in near(u.p,d+.1):
			var gap=a.p.distance_to(u.p)
			if gap<=d and a.role!="hand":
				d=gap
				lead=a
		if !lead:return
		s().aux.carrier=lead.id
		if s().marks[0].done==0:
			s().marks[0].done=s().clock
			v.tale.event("found")
			g.fx.ritual(u.p,4,1.1)
	# A hand held all the way: she runs just behind whoever came for her.
	if u.p.distance_to(lead.p)>1.15:
		if u.index>=u.route.size() or u.goal.distance_to(lead.p)>1.3:g.order(u,lead.p)

func home():return v.locate(task().get("to","home"))
func done():
	var u=girl()
	if !u:return false
	if ferried():return s().clock-aux("ferried")>=AFTER*HZ+8
	return u.p.distance_squared_to(home())<49.

func leave():
	var u=girl()
	if u:
		u.anchor=u.p
		u.goal=u.p
		u.index=u.route.size()
	s().caravan.clear()

func held():return aux("carrier")>0
func target():
	var u=girl()
	if held() and !ferried():return home()
	return u.p if u and !ferried() else rock()
func progress():
	if ferried():return "The ferryman has her"
	return "%s   %d:%02d"%["Home" if held() else "Reach her",left()/60,left()%60]
func hint():return "Run for home. She keeps up with whoever holds her hand." if held() and !ferried() else ""
func banner():return "The road is going under" if left()<=20 and !ferried() else ""
func ratio():
	if held():return .5+.5*clampf(1.-girl().p.distance_to(home())/maxf(1.,rock().distance_to(home())),0.,1.) if girl() else .5
	return .0
