extends Control
# Everything of a story scene that is flat: bars, words, dissolves. It never
# reads the simulation and never takes a click.
const PALE=Color("fff1d2")
const GOLD=Color("f1c676")
const NAMES={"GEORGE":"","NARRATOR":""}
var c
var bars=.0
var bars_goal=.0
var shade=.0
var shade_from=.0
var shade_goal=.0
var shade_time=.0
var shade_span=.0
var tone=Color.BLACK
var who=""
var words=""
var rows=[]
var word_age=.0
var word_life=.0
var title=""
var under=""
var title_age=.0
var title_life=.0
# Where the middle of a title stands, 0 left .. 1 right.
var title_x=.5
# What to do now, or where we go: a small heading and one plain sentence.
var head=""
var duty=""
var duty_age=.0
var duty_life=.0
var hint=.0
var held=.0
var serif
var plain
var strong

func _init(scene):
	c=scene
	name="StoryView"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	serif=face(["Cambria","Georgia","Times New Roman"],400)
	strong=face(["Segoe UI","Verdana","Noto Sans","DejaVu Sans","Liberation Sans"],600)
	plain=face(["Cambria","Georgia","Times New Roman"],400)

func face(names,weight,slope=false):
	var f=SystemFont.new()
	f.font_names=PackedStringArray(names+["Georgia","Noto Serif","DejaVu Serif","Liberation Serif"])
	f.font_weight=weight
	f.font_italic=slope
	f.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	f.hinting=TextServer.HINTING_NONE
	f.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
	return f

func tint(f,s,x,y,sz,col,shadow=1.):
	var at=Vector2(x,y)
	# A soft dark breath behind the letters instead of a box.
	draw_string_outline(f,at+Vector2(0,sz*.05),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,roundi(sz*.42),Color(.0,.012,.03,.30*col.a*shadow))
	draw_string_outline(f,at+Vector2(0,sz*.04),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,roundi(sz*.17),Color(.0,.012,.03,.62*col.a*shadow))
	draw_string(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func fold(f,s,sz,limit):
	var out=[]
	var line=""
	# A verse breaks where it was written.
	if "\n" in s:
		for part in s.split("\n",false):out.append_array(fold(f,part.strip_edges(),sz,limit))
		return out
	for word in s.split(" ",false):
		var next=word if line=="" else line+" "+word
		if f.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>limit and line!="":
			out.append(line)
			line=word
		else:line=next
	if line!="":out.append(line)
	# Even lines read better than one long and one orphan.
	if out.size()==2:
		var words0=s.split(" ",false)
		var best=INF
		for k in range(1,words0.size()):
			var a=" ".join(words0.slice(0,k))
			var b=" ".join(words0.slice(k))
			var wa=f.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
			var wb=f.get_string_size(b,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
			if maxf(wa,wb)>limit:continue
			var cost=absf(wa-wb)+(18. if a.right(1) not in [",",".",";","?","!",":"] else -60.)
			if cost<best:
				best=cost
				out=[a,b]
	return out

func speak(name0,text0,life):
	who=name0
	words=text0
	word_age=.0
	word_life=life
	rows=[]
	c.said.append([snappedf(c.t,.1),name0,text0])

func hush():
	word_life=minf(word_life,word_age+.35)

func headline(big,small,life):
	title=big
	under=small
	title_age=.0
	title_life=life

func order(small,text0,life):
	head=small
	duty=text0
	duty_age=.0
	duty_life=life

func fade(to,secs,col=Color.BLACK):
	shade_from=shade
	shade_goal=to
	shade_time=.0
	shade_span=secs
	tone=col
	if secs<=.0:shade=to

func step(dt):
	bars=move_toward(bars,bars_goal,dt*1.15)
	if shade_time<shade_span:
		shade_time+=dt
		shade=lerpf(shade_from,shade_goal,smoothstep(.0,1.,clampf(shade_time/maxf(.001,shade_span),.0,1.)))
	else:shade=shade_goal
	word_age+=dt
	title_age+=dt
	duty_age+=dt
	hint=maxf(.0,hint-dt)
	queue_redraw()

func _draw():
	var u=size.y/1080.
	if shade>.0:draw_rect(Rect2(Vector2.ZERO,size),Color(tone,shade))
	var h=roundf(smoothstep(.0,1.,bars)*maxf(size.y*.112,(size.y-size.x/2.39)*.5))
	if h>.5:
		draw_rect(Rect2(0,0,size.x,h),Color.BLACK)
		draw_rect(Rect2(0,size.y-h,size.x,h),Color.BLACK)
	if title!="" and title_age<title_life:
		var a=smoothstep(.0,1.3,title_age)*(1.-smoothstep(title_life-1.2,title_life,title_age))
		var sz=roundi(74*u)
		var spread=1.+.012*title_age
		var w0=serif.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		draw_set_transform(Vector2(size.x*title_x,size.y*.5),.0,Vector2.ONE*spread)
		tint(serif,title,-w0*.5,sz*.18,sz,Color(PALE,a))
		if under!="":
			var s2=roundi(25*u)
			var b=smoothstep(.7,1.9,title_age)*(1.-smoothstep(title_life-1.2,title_life,title_age))
			var w1=serif.get_string_size(under,HORIZONTAL_ALIGNMENT_LEFT,-1,s2).x
			var span=lerpf(.0,96.*u,b)
			draw_line(Vector2(-span,sz*.52),Vector2(span,sz*.52),Color(GOLD,.7*b),maxf(1.,1.3*u),true)
			tint(serif,under,-w1*.5,sz*.52+s2*1.7,s2,Color(GOLD,b))
		draw_set_transform(Vector2.ZERO)
	if duty!="" and duty_age<duty_life:
		var a=smoothstep(.0,.5,duty_age)*(1.-smoothstep(duty_life-.7,duty_life,duty_age))
		var s2=roundi(21*u)
		var sz=roundi(40*u*c.text_scale())
		var lines0=fold(serif,duty,sz,minf(size.x*.62,1160.*u))
		var y=maxf(h,size.y*.09)+66.*u
		var w0=strong.get_string_size(head,HORIZONTAL_ALIGNMENT_LEFT,-1,s2).x
		tint(strong,head,roundf(size.x*.5-w0*.5),roundf(y),s2,Color(GOLD,a))
		var span=lerpf(.0,70.*u,smoothstep(.1,.9,duty_age))
		draw_line(Vector2(size.x*.5-span,y+15.*u),Vector2(size.x*.5+span,y+15.*u),Color(GOLD,.7*a),maxf(1.,1.4*u),true)
		for i in lines0.size():
			var w1=serif.get_string_size(lines0[i],HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
			tint(serif,lines0[i],roundf(size.x*.5-w1*.5),roundf(y+62.*u+i*sz*1.22),sz,Color(PALE,a))
	if words!="" and word_age<word_life+.35:
		var a=smoothstep(.0,.22,word_age)*(1.-smoothstep(word_life,word_life+.35,word_age))
		var sz=roundi(35*u*c.text_scale())
		if rows.is_empty():rows=fold(plain,words,sz,minf(size.x*.62,1240.*u))
		var pitch=sz*1.28
		var base=size.y-maxf(h,size.y*.09)-pitch*rows.size()+sz*.42
		# On the picture, just above the lower bar, where eyes already are.
		if who!="":
			var s2=roundi(21*u)
			var w0=strong.get_string_size(who,HORIZONTAL_ALIGNMENT_LEFT,-1,s2).x
			tint(strong,who,roundf(size.x*.5-w0*.5),roundf(base-sz*1.02),s2,Color(GOLD,a))
		for i in rows.size():
			var w1=plain.get_string_size(rows[i],HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
			tint(plain,rows[i],roundf(size.x*.5-w1*.5),roundf(base+i*pitch),sz,Color(PALE,a))
	if hint>.0 or held>.0:
		var a=maxf(smoothstep(.0,.5,hint)*.8,1. if held>.0 else .0)
		var s2=roundi(19*u)
		var line="Hold Space to skip"
		var w0=strong.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,s2).x
		var at=Vector2(size.x-w0-74.*u,size.y-maxf(h*.5,34.*u)+s2*.35)
		draw_string(strong,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,s2,Color(PALE,a*.86))
		var mid=Vector2(size.x-46.*u,at.y-s2*.35)
		draw_arc(mid,11.*u,.0,TAU,36,Color(PALE,.25*a),2.*u,true)
		if held>.0:draw_arc(mid,11.*u,-PI*.5,-PI*.5+TAU*clampf(held,.0,1.),36,Color(GOLD,a),2.6*u,true)
