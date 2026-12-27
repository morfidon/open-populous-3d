extends Control

# Two answers for one boy on the beach. Nothing stops while you think.
const IVORY=Color("fff1cf")
const GOLD=Color("ffd475")
const INK=Color("0b161c")
const Carve=preload("res://carve.gd")
const WORDS=["Bring him in","Send him to the reeds"]
var job_ref
var boxes=[Rect2(),Rect2()]
var alpha=0.

func _init(job):
	job_ref=weakref(job)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name="BoyCard"

func pick(at):
	for i in 2:
		if boxes[i].has_point(at):return i
	return -1

func _process(dt):
	var job=job_ref.get_ref()
	alpha=move_toward(alpha,1. if job and job.asking()!=null else 0.,dt*4.)
	visible=alpha>0.
	if alpha<=0.:boxes=[Rect2(),Rect2()]
	queue_redraw()

func _draw():
	var job=job_ref.get_ref()
	if !job:return
	var g=job.g
	var h=g.hud
	if g.state!="play" or g.photo or h.book.showing() or (g.cinema and g.cinema.on_stage()):return
	var middle=(size.x+h.RAIL_WIDTH)*.5
	var y=roundf(size.y*.57)
	var wide=[196.,250.]
	var x=middle-(wide[0]+wide[1]+18.)*.5
	for i in 2:
		boxes[i]=Rect2(roundf(x),y,wide[i],46.)
		x+=wide[i]+18.
		var hot=boxes[i].has_point(g.cursor)
		if h.skinned:
			Carve.slices(self,"btn",boxes[i].grow(4.),Color(1,1,1,alpha))
			if hot:Carve.slices(self,"wash",boxes[i].grow(-2.),Color(1.,.92,.72,.17*alpha))
		else:
			var style=StyleBoxFlat.new()
			style.set_corner_radius_all(5)
			style.set_border_width_all(1)
			style.bg_color=Color(Color("31444c") if hot else Color("0d1928"),.95*alpha)
			style.border_color=Color(GOLD if hot else Color("947647"),alpha)
			style.shadow_color=Color(INK,.5*alpha)
			style.shadow_size=9
			style.anti_aliasing=true
			draw_style_box(style,boxes[i])
		var pen=h.bold if h.skinned else h.strong
		var long=h.width(pen,WORDS[i],18)
		draw_string(pen,Vector2(boxes[i].get_center().x-long*.5,y+29.).round(),WORDS[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(IVORY if hot else GOLD,alpha))
	# The time left is a line that gets shorter, not a number that shouts.
	var span=wide[0]+wide[1]+18.
	var k=1.-clampf(float(job.s().clock-job.aux("ask"))/(job.ANSWER*40.),0.,1.)
	draw_line(Vector2(middle-span*.5,y+58.),Vector2(middle+span*.5,y+58.),Color(INK,.6*alpha),4.,true)
	draw_line(Vector2(middle-span*.5*k,y+58.),Vector2(middle+span*.5*k,y+58.),Color(GOLD,.9*alpha),2.,true)
