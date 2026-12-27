extends RefCounted
# The page after an ending. It lies straight on the living last picture: no
# box, no score form. First what changed for these people, then who is home,
# then the hour and the honours, small, and the door to the next chapter.
# A scene may write its own with c.card(changed,[saved...]). The rows below
# are the plain ones, one per chapter, and one for each other mode.
const ROWS={
	"end_m01":["Somebody answered.",["One lantern, far across the water"]],
	"end_m02":["Seven children are warm by the fire.",["A mother and her seven","The ferryman's daughter"]],
	"end_m03":["{boats3} boats found the gap.",["The sailmaker","The families on the beach"]],
	"end_m04":["Everyone is at the fire.",["The carpenter","The net maker and Per","Pim, who draws, and Jory"]],
	"end_m05":["He was here. He left word.",["Pim's lamp, brought back as promised"]],
	"end_m06":["He's still there. He still takes his time.",["Two who stood where he could see them"]],
	"end_m07":["{homes7} families slept indoors.",["Everyone who slept on the water","A boy in a red coat"]],
	"end_m08":["{boats8} boats are home.",["Hanne's neighbours","Two old brothers and a bell"]],
	"end_m09":["There's a chair for you as well.",["Tam"]],
	"end_m10":["A lamp somebody has left burning.",["Everyone"]],
	"end_twin":["Nobody has to stand watch tonight.",[]],
	"end_long":["There was one fire here, and a lot of mud. Now it is a village.",[]],
}
# The same sentence when the count is not known.
const PLAIN={"end_m03":"The boats found the gap.","end_m07":"Every family slept indoors.","end_m08":"The boats are home."}
const NUMBERS=["ONE","TWO","THREE","FOUR","FIVE","SIX","SEVEN","EIGHT","NINE","TEN"]
var h
var g
var made=""
var changed=""
var saved=[]
var lines=[]
var name0=""
var over0=""
var facts=[]
var made_for=Vector2.ZERO

func _init(hud):
	h=hud
	g=hud.game

func wants()->bool:
	return g.cinema!=null and g.cinema.holding and g.state=="won" and g.Looks.on("story_card")

func compose():
	var key=str(g.world.get_instance_id())+str(g.stage_index)
	if made==key and !g.cinema.card_new:return
	made=key
	g.cinema.card_new=false
	var story=h.campaign.active()
	var id="end_m%02d"%(g.stage_index+1) if story else ("end_long" if g.expedition else "end_twin")
	var row=ROWS.get(id,["",[]])
	changed=row[0]
	saved=row[1].duplicate()
	if !g.cinema.card_text.is_empty():
		changed=g.cinema.card_text[0]
		saved=g.cinema.card_text[1]
	var memory={}
	if g.mission and g.mission.get("state") is Dictionary:memory=g.mission.state.get("memory",{})
	for word in ["boats3","homes7","boats8"]:
		if !changed.contains("{"+word+"}"):continue
		var n=int(memory.get(word,0)) if memory is Dictionary else 0
		if n>1:changed=changed.replace("{"+word+"}",str(n))
		else:changed=PLAIN[id]
	if story:
		over0="CHAPTER "+NUMBERS[g.stage_index]
		name0=h.campaign.record().name
	else:
		over0="THE LONG TIDE" if g.expedition else "THE TWIN GATES"
		name0="The tide has turned" if g.expedition else "Two gates, one light"
	lines=[]
	var alive=g.units.filter(func(u):return u.team==0 and u.hp>0.).size()
	var held=g.gates.filter(func(q):return q.own>0).size()
	facts=[[h.stamp(g.elapsed),"on the shore"]]
	if alive>0:facts.append([str(alive),"still standing"])
	if story:facts.append(["%d of %d"%[count(),g.atlas.count()],"lanterns lit"])
	else:facts.append(["%d of %d"%[held,g.gates.size()],"gates held"])

func count()->int:
	var n=0
	for i in g.atlas.count():
		if g.atlas.cleared(i) or i==g.stage_index:n+=1
	return n

func ease_in(age,at,span=.7)->float:
	return smoothstep(at,at+span,age)

# The page is set in the carved face of the interface when that look is on.
const C=preload("res://carve.gd")
func head():return h.carved if h.skinned else h.face
func note():return h.carved if h.skinned else h.strong
func plain():return h.pen if h.skinned else h.font

# No single word may stand alone on a last line: narrow the column instead.
func balanced(s,sz,w):
	var rows=h.wrap_words(head(),s,sz,w)
	if rows.size()<2 or !h.skinned:return rows
	for i in 14:
		var tighter=h.wrap_words(head(),s,sz,w*(1.-.035*(i+1)))
		if tighter.size()>rows.size():break
		rows=tighter
	return rows

func text(f,s,x,y,sz,col,align=0,limit=-1):
	if col.a<=.003:return
	h.brush.draw_set_transform(Vector2.ZERO)
	h.label(f,s,x+1.,y+2.,sz,Color(.0,.015,.03,.55*col.a),align,limit)
	h.label(f,s,x,y,sz,col,align,limit)

func draw():
	compose()
	var age=maxf(.0,g.final_t-g.result_wait)
	var size=h.size
	# One measure for the whole page, so it reads the same on every screen.
	var u=clampf(size.y/860.,.84,1.7)
	var x=roundf(clampf(size.x*.062,58.,190.))
	var w=minf(560.*u,size.x*.4)
	# A shore of shade on the reading side only. The picture stays a picture.
	var reach=minf(size.x*.66,x+w*1.7)
	var hold=x+w*.88
	var deep=Color(.006,.022,.045,.80)
	h.brush.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(hold,0),Vector2(hold,size.y),Vector2(0,size.y)]),PackedColorArray([deep,Color(deep,.60),Color(deep,.60),deep]))
	h.brush.draw_polygon(PackedVector2Array([Vector2(hold,0),Vector2(reach,0),Vector2(reach,size.y),Vector2(hold,size.y)]),PackedColorArray([Color(deep,.60),Color(deep,.0),Color(deep,.0),Color(deep,.60)]))
	var big=roundi(33*u)
	if lines.is_empty() or made_for!=size:
		made_for=size
		lines=balanced(changed,big,w)
	var story=h.campaign.active()
	var rows=mini(saved.size(),4)
	var pitch=roundf(42*u)
	var step_y=roundf(32*u)
	var tall=(156.+(60. if rows else 14.)+96.+(150. if story else 128.))*u+lines.size()*pitch+rows*step_y
	var y=roundf(maxf(46.,(size.y-tall)*.5))
	var a=ease_in(age,.0)
	text(note(),over0,x,y+14*u,roundi(16*u),Color(h.HONEY,a))
	text(head(),name0,x-1,y+58*u,roundi(38*u),Color(h.PALE,ease_in(age,.12)),0,w+40)
	y+=roundf(84*u)
	road(x,y,w,ease_in(age,.3,1.1),age,story)
	y+=roundf(68*u)
	# What changed is the headline. It is why anybody did this.
	for i in lines.size():
		text(head(),lines[i],x,y+i*pitch,big,Color("ffe3ab",ease_in(age,.6+i*.16)))
	y+=(lines.size()-1)*pitch
	if rows:
		y+=roundf(50*u)
		text(note(),"HOME TONIGHT",x,y,roundi(14*u),Color(h.HONEY,.9*ease_in(age,1.1)))
		y+=roundf(32*u)
		for i in rows:
			var k=ease_in(age,1.25+i*.2)
			wick(Vector2(x+7*u,y-6.5*u),k,age+i,u)
			text(plain() if h.skinned else h.face,saved[i],x+26*u,y,roundi(21*u),Color(h.PALE,k),0,w-26*u)
			y+=step_y
	else:y+=roundf(44*u)
	y+=roundf(20*u)
	var step=minf(165.*u,w/maxi(1,facts.size()))
	var quiet=ease_in(age,1.7)
	for i in facts.size():
		text(note(),facts[i][0],x+i*step,y,roundi(18*u),Color(h.SHELL,quiet*.92))
		text(plain(),facts[i][1],x+i*step,y+21*u,roundi(14*u),Color(h.PALE,quiet*.92))
	y+=roundf(48*u)
	var menu=h.stone.glass
	menu.begin("victory")
	var tall0=roundf(54*minf(u,1.25))
	if story and h.victory_next():
		var following=g.atlas.entry(g.stage_index+1)
		menu.button("mission_next",Rect2(x,y,roundf(w*.68),tall0),"Next: "+following.name,true)
		menu.button("replay",Rect2(x+roundf(w*.68)+12,y,w-roundf(w*.68)-12,tall0),"Play again")
	else:menu.button("replay",Rect2(x,y,w,tall0),"Play this chapter again" if story else "Play this world again",true)
	y+=tall0+12
	var third=roundf((w-20.)/3.)
	menu.button("campaign" if story else "play",Rect2(x,y,third,44),"Campaign" if story else "New world")
	menu.button("menu",Rect2(x+third+10,y,third,44),"Main menu")
	menu.button("exit",Rect2(x+(third+10)*2.,y,third,44),"Exit game")
	if h.victory_practice():text(h.font,"Practice run. Saving and unlocks are off.",x,y+68,15,Color(h.PALE,quiet))
	elif story and g.atlas_log and g.atlas_log.warning!="":text(h.font,"Progress is in memory only.",x,y+68,15,Color(h.PALE,quiet))

func wick(p,k,age,u=1.):
	if k<=.0:return
	var f=.86+.14*sin(age*5.1)*sin(age*3.3+1.)
	for i in 5:h.brush.draw_circle(p,(2.5+i*2.9)*u,Color(1.,.62,.2,.085*k*f),true,-1.,true)
	h.brush.draw_circle(p,3.1*u,Color(1.,.86,.55,k),true,-1.,true)

# One carved lantern: iron while it waits, warm once it burns.
func lantern(p,on,shown,age,now):
	if shown<=.0:return
	var pulse=1.+.55*exp(-pow(age-2.0,2.)*5.) if now else 1.
	if on>.0:
		for j in 6:h.brush.draw_circle(p,5.+j*3.2*pulse,Color(1.,.62,.2,.060*on*shown),true,-1.,true)
	var a=C.AT.i_lantern
	var k=.78*(1.+.10*(pulse-1.))
	h.brush.draw_circle(p,10.5,Color(.02,.06,.08,.72*shown),true,-1.,true)
	h.brush.draw_texture_rect_region(C.SHEET,Rect2(p-a[1]*k*.5,a[1]*k),a[0],Color(.42,.50,.54,.9*shown).lerp(Color(1.12,1.06,.96,shown),on))

# Ten lanterns on one line. Tonight's is lit while you watch.
func road(x,y,w,k,age,story):
	if !story:
		h.brush.draw_line(Vector2(x,y+8),Vector2(x+w*.55*k,y+8),Color(h.HONEY,.55),1.5,true)
		return
	var total=g.atlas.count()
	var step=minf(44.,(w-14.)/maxi(1,total-1))
	h.brush.draw_line(Vector2(x+6,y+8),Vector2(x+6+step*(total-1)*k,y+8),Color(h.BRASS,.5*k),1.2,true)
	for i in total:
		var p=Vector2(x+6+step*i,y+8)
		var on=1. if g.atlas.cleared(i) and i!=g.stage_index else .0
		if i==g.stage_index:on=ease_in(age,1.25,.9)
		var shown=clampf(k*total-i,.0,1.)
		if h.skinned:
			lantern(p,on,shown,age,i==g.stage_index)
			continue
		h.brush.draw_circle(p,4.6,Color(.03,.09,.12,shown),true,-1.,true)
		h.brush.draw_arc(p,4.6,.0,TAU,24,Color(h.BRASS,.75*shown),1.2,true)
		if on>.0:
			var pulse=1.+.55*exp(-pow(age-2.0,2.)*5.) if i==g.stage_index else 1.
			for j in 6:h.brush.draw_circle(p,3.+j*2.7*pulse,Color(1.,.62,.2,.07*on*shown),true,-1.,true)
			h.brush.draw_circle(p,3.1,Color(1.,.85,.53,on*shown),true,-1.,true)
