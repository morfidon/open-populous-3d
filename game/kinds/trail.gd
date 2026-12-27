extends "res://kinds/base.gd"

# Following something you can't quite see. Points at equal parts of the real
# path from `from` to the site. TASKS: mode sight|sound|search, n people at
# the end, steps (3), reveal (7). The next clue fires event "clueN" when one
# of ours is close, "wrong" when nobody has been near the path for a while.
const STRAY=14.
func points():
	if s().marks.is_empty():
		var from=v.locate(task().get("from","home"))
		var line=w.path(w.nearest(from,8),w.nearest(site(),8))
		var total=0.
		for i in range(1,line.size()):total+=line[i-1].distance_to(line[i])
		var steps=int(task().get("steps",3))
		for k in steps:
			var need=total*(k+1.)/(steps+1.)
			var p=line[0] if line.size() else site()
			for i in range(1,line.size()):
				var step0=line[i-1].distance_to(line[i])
				if need<=step0:
					p=line[i-1].move_toward(line[i],need)
					break
				need-=step0
			s().marks.append({"id":"clue%d"%(k+1),"p":p,"at":0,"done":0})
		s().marks.append({"id":"end","p":site(),"at":0,"done":0})
	return s().marks

func reveal():return float(task().get("reveal",7.))
func following():
	for m in s().marks:
		if m.done==0:return m
	return null

func step():
	if s().clock%8:return
	var row=points()
	var m=following()
	if m==null:return
	if m.at==0:m.at=s().clock
	var close=near(m.p,reveal())
	if m.id!="end" and !close.is_empty():
		m.done=s().clock
		s().count+=1
		s().timer=0
		v.tale.event("clue%d"%s().count)
		v.tale.event("turn%d"%s().count)
		g.fx.ritual(m.p,4,1.)
		return
	var lost=true
	for k in row.size():
		if near(row[k].p,STRAY).size()>0:lost=false
	s().timer=s().timer+8 if lost else 0
	if s().timer>6*HZ:
		s().timer=0
		if s().clock-m.at>12*HZ:v.tale.event("wrong")

func done():
	var m=following()
	if s().clock%8 or m==null or m.id!="end":return false
	return near(m.p,5.3).size()>=int(task().n)

# Which clue is next, for sound sources and scenery.
func next_clue():
	var m=following()
	return m.p if m!=null else site()
# The marker is honest only to within a wide ring, so eyes do the work.
func target():
	var m=following()
	if m==null:return site()
	var wide=2.5+minf(4.,.1*(s().clock-m.at)/HZ)
	return m.p+Vector2.from_angle(float(s().count)*2.4+v.index)*(6.5-wide)
func progress():return "%d / %d found"%[s().count,maxi(1,s().marks.size()-1)] if s().count<s().marks.size()-1 else "Almost there"
func ratio():return float(s().count)/maxf(1.,s().marks.size())
func render(_dt):pass
