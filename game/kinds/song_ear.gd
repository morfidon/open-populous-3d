extends Control

# What the song looks like. The right mouth sends out three gold ripples, an
# echo sends one thin pale one, a second later. A mouth outside the picture
# ripples at the edge of the screen, on its own side. The words are written
# below, so nobody needs speakers to find him.
const Looks=preload("res://looks.gd")
const GOLD=Color("ffbe45")
const PALE=Color("dbe6ef")
const INK=Color("0b161c")
const IVORY=Color("fff1cf")
var song_ref
var g
var sung=-1
var glow=0.
var words=0.

func _init(song):
	song_ref=weakref(song)
	g=song.g
	name="SongInTheFog"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func step(dt):
	var song=song_ref.get_ref()
	if !song:return
	glow+=dt
	var t=song.ringing()
	var at=song.aux("sung")
	if at>0 and at!=sung:
		sung=at
		if t<1.5:_voice(song)
	words=move_toward(words,1. if t>=0. and t<song.span(song.fork())+.3 else 0.,dt*3.)
	queue_redraw()

# The recording itself comes from the mouth. Echoes follow it by a breath.
func _voice(song):
	var clip="c45_"+song.LINES[song.fork()-1]
	if !ResourceLoader.exists("res://sound/"+clip+".ogg"):return
	var loud=1. if song.still() else .66
	g.mixbus.spot(clip,song.truth().p,loud,.5,940)

func _draw():
	var song=song_ref.get_ref()
	if !song or g.state!="play" or g.photo or g.booting or !g.hud.visible or g.hud.book.showing() or (g.cinema and g.cinema.on_stage()):return
	var t=song.ringing()
	if t>=0.:
		for i in 3:
			var m=song.mouth(song.fork(),i)
			if m.done==0 or i==0:_ripple(m.p,t-(1.1 if i else 0.),i==0,song.still())
	elif Looks.on("snow_rings"):
		# Between two lines: the mouths outside the picture wait at its edge.
		for m in song.calls():_edge(m.p)
	if words>.01:
		var h=g.hud
		var line=song.v.Director.words(song.LINES[song.fork()-1])[1]
		if song.fork()==3:line+=" -"
		var middle=(size.x+h.RAIL_WIDTH)*.5
		var y=size.y-170.
		var span=h.width(h.font,line,23)
		var box=StyleBoxFlat.new()
		box.bg_color=Color(INK,.88*words)
		box.set_corner_radius_all(16)
		box.shadow_color=Color(INK,.35*words)
		box.shadow_size=18
		draw_style_box(box,Rect2(middle-span*.5-34.,y-46.,span+68.,66.))
		draw_string(h.strong,Vector2(middle-h.width(h.strong,"Someone singing",15)*.5,y-24.),"Someone singing",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(GOLD,words))
		draw_string(h.font,Vector2(middle-span*.5,y+4.),line,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color(IVORY,words))

func _ripple(p,t,right,still):
	if t<0. or t>4.6:return
	var fade=smoothstep(0.,.4,t)*(1.-smoothstep(3.2,4.6,t))*((1. if still else .8) if right else (.62 if still else .55))
	var at=g.position2(p,.5)
	var frame=Rect2(g.hud.RAIL_WIDTH+34.,84.,size.x-g.hud.RAIL_WIDTH-68.,size.y-250.)
	var inside=g.visible_at(p) and frame.has_point(at)
	var middle=frame.get_center()
	var dir=(at-middle).normalized() if g.visible_at(p) else (middle-at).normalized()
	if !inside:
		var k=INF
		if absf(dir.x)>.001:k=minf(k,frame.size.x*.5/absf(dir.x))
		if absf(dir.y)>.001:k=minf(k,frame.size.y*.5/absf(dir.y))
		at=middle+dir*k
	if inside and Looks.on("snow_rings"):
		_on_the_snow(p,t,right,fade)
		return
	for i in (3 if right else 1):
		var r=fposmod(t*26.+i*22.,66.)+10.
		var c=Color(GOLD if right else PALE,fade*(1.-smoothstep(46.,76.,r)))
		var from=0. if inside else dir.angle()+PI-.95
		var to=TAU if inside else dir.angle()+PI+.95
		draw_arc(at,r,from,to,48,Color(INK,c.a*.72),8.5 if right else 4.6,true)
		draw_arc(at,r,from,to,48,c,4.4 if right else 2.,true)

# Rings that lie on the ground round the mouth and run outwards.
func _on_the_snow(p,t,right,fade):
	for i in (3 if right else 1):
		var r=fposmod(t*.9+i*.75,2.25)+.45
		var c=Color(GOLD if right else PALE,fade*smoothstep(.45,.75,r)*(1.-smoothstep(1.7,2.7,r)))
		if c.a<.01:continue
		var ring=PackedVector2Array()
		for k in 41:ring.append(g.position2(p+Vector2.from_angle(TAU*k/40.)*r,.06))
		draw_polyline(ring,Color(INK,c.a*.6),7. if right else 3.,true)
		draw_polyline(ring,c,3.6 if right else 1.5,true)

# A small arrow at the edge of the picture, towards a mouth that is not in it.
func _edge(p):
	var frame=Rect2(g.hud.RAIL_WIDTH+40.,92.,size.x-g.hud.RAIL_WIDTH-80.,size.y-270.)
	var at=g.position2(p,1.)
	var seen=g.visible_at(p)
	if seen and at.x>g.hud.RAIL_WIDTH+20. and at.x<size.x-20. and at.y>80. and at.y<size.y-150.:return
	var middle=frame.get_center()
	var dir=(at-middle).normalized() if seen else (middle-at).normalized()
	var k=INF
	if absf(dir.x)>.001:k=minf(k,frame.size.x*.5/absf(dir.x))
	if absf(dir.y)>.001:k=minf(k,frame.size.y*.5/absf(dir.y))
	var q=middle+dir*(k-4.*absf(sin(glow*2.4)))
	var side=dir.orthogonal()
	for push in [0.,9.]:
		var tip=PackedVector2Array([q-dir*(7.+push)+side*13.,q-dir*push,q-dir*(7.+push)-side*13.])
		draw_polyline(tip,Color(INK,.85),7.5,true)
		draw_polyline(tip,GOLD,3.4,true)
