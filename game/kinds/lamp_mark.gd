extends Control

# Who we are walking with, seen through leaves and from far away: a small
# paper lantern over the man who carries it, at the edge of the picture when
# he is somewhere else, and a pale dot over everyone who follows him.
const Looks=preload("res://looks.gd")
const GOLD=Color("ffcb62")
const INK=Color("0b161c")
const IVORY=Color("fff1cf")
var kind_ref
var g
var lamp
var others=[]
var glow=0.
var shown=0.
var at=Vector2.INF

func _init(kind):
	kind_ref=weakref(kind)
	g=kind.g
	name="LampMark"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func step(dt,u,walkers=[]):
	glow+=dt
	lamp=u if u and u.hp>0. else null
	others=walkers
	shown=move_toward(shown,1. if lamp else 0.,dt*2.5)
	if lamp:at=lamp.p
	queue_redraw()

func _draw():
	if !Looks.on("lamp_sign") or !kind_ref.get_ref() or shown<=.01 or g.state!="play" or g.photo or g.booting or !g.hud.visible or g.hud.book.showing() or (g.cinema and g.cinema.on_stage()):return
	var frame=Rect2(g.hud.RAIL_WIDTH+40.,92.,size.x-g.hud.RAIL_WIDTH-80.,size.y-270.)
	for u in others:
		if u.hp<=0. or !g.visible_at(u.p):continue
		var q=g.position2(u.p,.86)
		if !frame.has_point(q):continue
		draw_circle(q,4.6,Color(INK,.72))
		draw_circle(q,2.9,IVORY)
	if at==Vector2.INF:return
	var seen=g.visible_at(at)
	var p=g.position2(at,1.02)
	if seen and frame.has_point(p):
		_lantern(p+Vector2(0,-13.),1.)
		return
	var middle=frame.get_center()
	var dir=(p-middle).normalized() if seen else (middle-p).normalized()
	var k=INF
	if absf(dir.x)>.001:k=minf(k,frame.size.x*.5/absf(dir.x))
	if absf(dir.y)>.001:k=minf(k,frame.size.y*.5/absf(dir.y))
	p=middle+dir*k
	_lantern(p,1.15)
	var side=dir.orthogonal()
	var tip=PackedVector2Array([p+dir*21.+side*6.,p+dir*28.,p+dir*21.-side*6.])
	draw_polyline(tip,Color(INK,.8*shown),6.5,true)
	draw_polyline(tip,Color(GOLD,shown),3.,true)

func _lantern(p,s):
	var flame=.93+.05*sin(glow*8.3)+.03*sin(glow*13.7)
	draw_circle(p,17.*s,Color(GOLD,.10*shown*flame))
	draw_circle(p,12.*s,Color(GOLD,.14*shown*flame))
	var body=PackedVector2Array()
	for row in [[-.52,-1.],[.52,-1.],[.86,-.35],[.8,.25],[.5,.95],[-.5,.95],[-.8,.25],[-.86,-.35]]:body.append(p+Vector2(row[0]*8.6,row[1]*9.6)*s)
	var edge=body.duplicate()
	edge.append(body[0])
	draw_polyline(edge,Color(INK,.85*shown),5.,true)
	draw_colored_polygon(body,Color(Color("e8892b").lerp(GOLD,flame-.2),shown))
	draw_circle(p+Vector2(0,3.4)*s,3.4*s,Color(Color("fff6da"),shown*flame))
	draw_line(p+Vector2(-4.4,-9.6)*s,p+Vector2(4.4,-9.6)*s,Color(Color("6b3a1a"),shown),2.2,true)
	draw_line(p+Vector2(-4.2,9.2)*s,p+Vector2(4.2,9.2)*s,Color(Color("6b3a1a"),shown),2.2,true)
