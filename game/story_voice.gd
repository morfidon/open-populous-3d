extends Control

# The voices of the campaign, while the game goes on. One line at a time in
# the lower part of the screen, with the name of whoever speaks, a small
# mark over their head when they are on the map, and the one button a beat
# may bring (raise the flag, ring the bell).
const IVORY=Color("fff1cf")
const GOLD=Color("ffd475")
const INK=Color("0b161c")
# Who speaks can often be found on the map.
const PEOPLE={"Lamp keeper":"guide","Ferryman":"guide","Sailmaker":"guide","Pilot":"guide","Small girl":"small","Navigator":"hero","Wind reader":"guide","Bell keeper":"guide",
	"Runner":"guide","Hanne":"guide","Tam":"guide"}
var tale_ref
var g
var h
var shown=""
var words=""
var who=""
var rows=[]
var age=0.
var alpha=0.
var tries=0.
var voiced=false
var key_box=Rect2()
# Where the small arrows stand while they rest, and how far down the thing they
# point at goes. The gate labels keep clear of both. See lay_out().
var arrows=PackedVector3Array()
var laid=-1
var face={}
var glow=0.
var pulse=0.
var hushed=false
var drawn_in="play"

func _init(tale):
	tale_ref=weakref(tale)
	g=tale.g
	h=g.hud
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name="StoryVoice"
	process_mode=Node.PROCESS_MODE_ALWAYS

func v():
	var tale=tale_ref.get_ref()
	return tale.v if tale else null

# The HUD outlives every match, so this node has to go by itself: after a retry,
# a load, the way to the menu or into another match its mission is not the one
# being played. Lines still to come are in the mission's own state, not here.
func _process(_dt):
	var tale=tale_ref.get_ref()
	if !tale or !g.mission or g.mission.tale!=tale:leave()
	# step() asks for a new picture only while the game runs. Pause, defeat and
	# victory have to take the line off the screen once, Resume brings it back.
	if g.state!=drawn_in:
		drawn_in=g.state
		queue_redraw()

func leave():
	if is_queued_for_deletion():return
	if shown!="" and g.mixbus.lesson_id==shown:g.mixbus.end_tutor()
	if hushed:g.mixbus.scene_music=1.
	hide()
	queue_free()

static func plate(name0):
	return "" if name0 in ["narrator","George","Song"] else name0

func step(dt):
	var mission=v()
	if !mission:return
	age+=dt
	var line=mission.state.say
	if line!=shown:
		if line!="":
			shown=line
			var row=mission.Director.words(line)
			who=plate(row[0])
			words=row[1]
			if line.begins_with("song_"):
				who=""
				words=""
			rows=[]
			age=0.
			tries=0.
			# The opening scene has just said this one, with the order on the picture.
			voiced=false
			if g.cinema and g.cinema.told==line:
				g.cinema.told=""
				voiced=true
				words=""
		elif alpha<=0.:shown=""
	if line!="" and !voiced and tries<1.5:
		# A reload inside a line keeps the words and skips the sound.
		if (mission.state.clock-mission.state.say_at)*.025<1.6:voiced=g.mixbus.tutor(line)
		tries+=dt
	var target=1. if line!="" and words!="" and g.lesson.id=="" else 0.
	alpha=move_toward(alpha,target,dt*(6. if target>alpha else 3.5))
	face=mission.button()
	# Nothing has moved for a long time: the place itself calls, softly.
	pulse+=dt
	if pulse>4. and mission.tale.pulsing() and g.marking<=.0 and !mission.silent() and mission.target()!=null:
		pulse=0.
		g.clickmark=mission.target()
		g.marking=1.6
	glow+=dt
	# While we wait for an answer there is no music at all, only the sea.
	if "scene_music" in g.mixbus and !("cinema" in g and g.cinema and g.cinema.active()):
		if mission.silent():
			g.mixbus.scene_music=move_toward(g.mixbus.scene_music,0.,dt*.4)
			hushed=true
		elif hushed:
			g.mixbus.scene_music=move_toward(g.mixbus.scene_music,1.,dt*.5)
			hushed=g.mixbus.scene_music<1.
	queue_redraw()

func speaker_unit():
	var mission=v()
	if !mission:return null
	match PEOPLE.get(who,""):
		"guide":return mission._traveller()
		"small":return g.by_id(mission.state.small[0]) if !mission.state.small.is_empty() else null
		"hero":return g.leader
	return null

func event(e):
	if !(e is InputEventMouseButton) or e.button_index!=MOUSE_BUTTON_LEFT or face.is_empty():return false
	if !key_box.has_point(e.position):return false
	if e.pressed and v():v().press_button()
	return true

func _point(at,a):
	var tip=PackedVector2Array([at+Vector2(-10,-9),at,at+Vector2(10,-9)])
	draw_polyline(tip,Color(INK,.8*a),7.,true)
	draw_polyline(tip,Color(GOLD,a),3.4,true)

func on_show():
	return !(g.state!="play" or g.photo or g.booting or !h.visible or h.book.showing() or (g.cinema and g.cinema.on_stage()))

# The place of the button and the arrows in this picture. The field labels ask
# first, this node draws later: both work with the same numbers.
func lay_out():
	var picture=Engine.get_frames_drawn()
	if laid==picture:return
	laid=picture
	key_box=Rect2()
	arrows.clear()
	if !on_show():return
	if !face.is_empty() and !h.campaign.breathing():
		var banner=h.campaign.banner_box()
		var w0=maxf(168.,h.width(h.strong,face.label,16)+58.)
		key_box=Rect2(roundf(banner.get_center().x-w0*.5),banner.end.y+(52. if g.lesson.id=="" or g.lesson.folded else maxf(52.,g.lesson.bounds.end.y-banner.end.y+10.)),w0,38.)
	if !v() or !v().scene_job():return
	for call in v().scene_job().calls():
		if !g.visible_at(call.p):continue
		var at=g.position2(call.p,call.h)+Vector2(0,-5.)
		if at.x<h.RAIL_WIDTH+20. or at.y<80.:continue
		var foot=g.position2(call.p).y
		# Behind the button nobody sees it: it steps out below, as long as
		# there is still something of the thing left to point at.
		if key_box.size.x>0. and at.x>key_box.position.x-14. and at.x<key_box.end.x+14. and at.y>key_box.position.y-4. and at.y<key_box.end.y+20.:
			at.y=key_box.end.y+20.
			if at.y>foot-8.:continue
		arrows.append(Vector3(at.x,at.y,foot))

func _draw():
	lay_out()
	if !on_show():return
	var middle=(size.x+h.RAIL_WIDTH)*.5
	var said=Rect2()   # the speech box: no arrow is drawn over its letters
	if alpha>.004 and words!="":
		var px=22
		if rows.is_empty():rows=h.wrap_words(h.font,words,px,680.)
		var span=0.
		for row in rows:span=maxf(span,h.width(h.font,row,px))
		var head=24. if who!="" else 0.
		var tall=rows.size()*29.+head+26.
		var box=Rect2(roundf(middle-span*.5-30.),roundf(size.y-126.-tall),span+60.,tall)
		_shade(box,.74*alpha)
		said=box.grow(12.)
		var y=box.position.y+14.
		if who!="":
			_text(h.strong,who,middle,y+15.,16,Color(GOLD,alpha),1,span+20.)
			y+=head
		for row in rows:
			_text(h.font,row,middle,y+22.,px,Color(IVORY,alpha),1,720.)
			y+=29.
		var u=speaker_unit()
		if u and u.hp>.0 and !u.ship and g.visible_at(u.p):
			var at=g.position2(u.p,1.25 if u.hero else .98)
			if at.x>h.RAIL_WIDTH+20. and at.y>70. and !said.has_point(at):
				_point(at+Vector2(0,-5.-4.*absf(sin(glow*2.4))),alpha)
	# A small arrow over whoever or whatever is waiting for us.
	for at in arrows:
		if !said.has_point(Vector2(at.x,at.y)):_point(Vector2(at.x,at.y-4.*absf(sin(glow*2.4))),1.)
	if key_box.size.x>0.:
		var w0=key_box.size.x
		var hot=key_box.has_point(g.cursor)
		_card(key_box,Color("31444c") if hot else Color("0d1928f2"),GOLD if hot or face.on else Color("947647"))
		var p=key_box.position+Vector2(22.,19.)
		if face.id=="flag":
			draw_line(p+Vector2(-4,10),p+Vector2(-4,-10),IVORY,2.,true)
			var up=-8. if !face.on else 2.
			draw_colored_polygon(PackedVector2Array([p+Vector2(-3,up),p+Vector2(10,up+2),p+Vector2(7,up+5),p+Vector2(10,up+8),p+Vector2(-3,up+7)]),Color("5f9be0"))
		elif v().scene_job() and v().scene_job().has_method("sign"):v().scene_job().sign(self,p,IVORY)
		elif face.id=="bell":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-2,-8),p+Vector2(2,-8),p+Vector2(5,-3),p+Vector2(6,4),p+Vector2(9,7),p+Vector2(-9,7),p+Vector2(-6,4),p+Vector2(-5,-3)]),GOLD if face.on else IVORY)
			draw_circle(p+Vector2(0,9),2.2,IVORY)
		else:
			# There and back.
			for side in [-1.,1.]:
				var q=p+Vector2(1.,4.5*side)
				draw_line(q-Vector2(8.*side,0),q+Vector2(8.*side,0),IVORY,2.,true)
				draw_polyline(PackedVector2Array([q+Vector2(4.*side,-3.5),q+Vector2(8.*side,0),q+Vector2(4.*side,3.5)]),IVORY,2.,true)
		_text(h.strong,face.label,key_box.get_center().x+13.,key_box.position.y+25.,16,IVORY if hot else GOLD,1,w0-44.)

func _text(f,t,x,y,px,c,align=0,limit=-1.):
	var long=h.width(f,t,px)
	while limit>0. and long>limit and px>11:
		px-=1
		long=h.width(f,t,px)
	draw_string(f,Vector2(x-long*align*.5,y).round(),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _card(r,fill,edge):
	var style=StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.set_border_width_all(1)
	style.bg_color=fill
	style.border_color=edge
	style.anti_aliasing=true
	draw_style_box(style,r)

# A soft shade behind the words, no box: the field stays in view.
func _shade(r,strength):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(INK,strength*.82)
	style.set_corner_radius_all(15)
	style.shadow_color=Color(INK,strength*.5)
	style.shadow_size=16
	style.anti_aliasing=true
	draw_style_box(style,r)
