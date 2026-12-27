extends "res://kinds/base.gd"

# Mission 9. The battle is over, the smoke has come down, and he isn't where
# he stood. Three people kneel in it. No marker and no music for a while;
# after forty seconds a wide ring, after seventy a close one.
# marks: a, b (somebody else), tam. at: 0, done: tick somebody of ours came.
const Oracle=preload("res://oracle.gd")
const CLOSE=2.7
const SAID={"a":"Not him. A boy from the green village, sitting up.","b":"Not him. One of theirs. Someone has given her water."}

func enter():
	var ours=near(site(),22.)
	var middle=Vector2.ZERO
	for u in ours:middle+=u.p
	middle=site() if ours.is_empty() else middle/ours.size()
	var away=(site()-middle).angle() if middle.distance_to(site())>.5 else -.6
	var rows=[["a",away-1.5,7.5],["b",away+1.3,8.5],["tam",away+.15,11.]]
	s().marks.clear()
	for row in rows:
		var p=null
		for r in [row[2],row[2]-2.,row[2]+2.,5.]:
			var q=w.nearest(site()+Vector2.from_angle(row[1])*r,5)
			if q!=null and w.reachable(q,site()):
				p=q
				break
		if p==null:p=site()
		s().marks.append({"id":row[0],"p":p,"at":s().clock,"done":0})
	# Nobody saw where he went.
	var u=_him()
	if !u:
		s().caravan.clear()
		u=v.guest(s().marks[2].p)
	if u:
		g.combat.unpin(u)
		u.p=s().marks[2].p
		Oracle.halt(u)
		u.hp=u.max
		g.place_unit(u)
	# Somebody kneels in the other two places too.
	var taken=0
	for o in g.units:
		if taken>=2:break
		if o.team or !o.has("front") or o.hp<=0. or o.trance or o.foe:continue
		if o.p.distance_to(s().marks[taken].p)<9.:
			g.order(o,s().marks[taken].p)
			taken+=1

func _him():
	var u=g.by_id(s().caravan[0]) if !s().caravan.is_empty() else null
	return u if u and !u.team else null

func step():
	if s().clock%8:return
	var u=_him()
	if u:
		u.stun=maxf(u.stun,.4)
		u.hp=u.max
	for m in s().marks:
		if m.done or near(m.p,CLOSE).is_empty():continue
		m.done=s().clock
		if SAID.has(m.id):
			s().count+=1
			g.inform(SAID[m.id],3.6)
			v.tale.event("near%d"%s().count)
		else:g.fx.ritual(m.p,4,1.)

func found():return s().marks.size()==3 and s().marks[2].done>0
func done():return s().clock%8==0 and found() and s().clock-s().marks[2].done>=HZ and age()>=6*HZ
func leave():
	var u=_him()
	if u:u.stun=0.
	Oracle.lift(g)

func waited():return age()/float(HZ)
func silent():return waited()>18. and waited()<40. and !found()
func target():
	if s().marks.size()<3 or waited()<40.:return site()
	var p=s().marks[2].p
	return p.lerp(site(),.45) if waited()<70. else p
func hint():
	if waited()<40.:return ""
	return "Try the far side of the stone, away from where you stood." if waited()<70. else "There, in the smoke. Somebody is kneeling."
func progress():return "In the smoke"
func ratio():return minf(.8,.3*s().count)
func calls():return []
func render(_dt):Oracle.veil(g,smoothstep(0.,2.5,waited()),Oracle.SMOKE,11.)
