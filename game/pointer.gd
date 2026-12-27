extends Control

# One viewport-space cursor above menus and the world. The texture reaches
# the capture pass too, so no additional arrow is needed from the video packer.
const Art=preload("res://pointer_art.gd")
const Query=preload("res://pointer_query.gd")
var g
var art
var query
var automated=false
var diagnostic=false
var native_hidden=false
var inside=true
var modal=0
var drawn=false
var kind="arrow"
var point=Vector2.ZERO
var screen_box=Rect2()
var press_at=-1000

func _init(game):
	g=game
	query=Query.new(game)
	var args=OS.get_cmdline_user_args()
	automated=args.has("--test-run") or DisplayServer.get_name()=="headless"
	diagnostic=args.has("pointer_ui")
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	process_priority=95

func in_frame():
	return drawn and is_visible_in_tree() and art!=null

func suspend(picker):
	modal+=1
	restore_native()
	picker.tree_exited.connect(dialog_done,CONNECT_ONE_SHOT)

func dialog_done():
	modal=maxi(0,modal-1)

func restore_native():
	if native_hidden and Input.mouse_mode==Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	native_hidden=false
	hide_sprite()

func hide_sprite():
	if drawn:
		drawn=false
		queue_redraw()

func _notification(what):
	if what==NOTIFICATION_WM_MOUSE_ENTER:
		inside=true
	elif what==NOTIFICATION_WM_MOUSE_EXIT:
		inside=false
		restore_native()
	elif what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_EXIT_TREE:
		restore_native()

func notice(e):
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		press_at=Time.get_ticks_msec()
	if e is InputEventMouseMotion and !inside and Rect2(Vector2.ZERO,size).has_point(e.position):
		inside=true

# Keep the point under the physical cursor completely still while the emblem
# presses in and returns. Snap motion, never tween it towards the mouse.
func box_for(id,p,px,age):
	var span=maxf(40.,40.*px)
	var dip=.0
	if age>=0 and age<138:
		var t=float(age)/138.
		dip=sin(t*PI)*.084
	var edge=roundf(span*(1.-dip))
	var start=(p*px-Art.CUTS[id][0]*(edge/float(Art.N))).round()/px
	return Rect2(start,Vector2(edge,edge)/px)

func _process(_dt):
	if !is_inside_tree() or g.exit_requested or modal or !is_visible_in_tree() or size.x<=0. or size.y<=0.:
		restore_native()
		return
	var forced=null
	var mouse
	if automated:
		# A test run never changes the real cursor. Ordinary image tests stay clean.
		if forced==null and !diagnostic:
			hide_sprite()
			return
		mouse=forced if forced!=null else g.cursor
	else:
		if !get_window().has_focus() or !inside:
			restore_native()
			return
		mouse=get_viewport().get_mouse_position()
	if mouse==null or !Rect2(Vector2.ZERO,size).has_point(mouse):
		restore_native()
		return
	if !automated:
		if Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
			native_hidden=true
		elif !native_hidden or Input.mouse_mode!=Input.MOUSE_MODE_HIDDEN:
			restore_native()
			return
	if g.photo and g.state=="play":
		hide_sprite()
		return
	if !art:art=Art.new()
	var id=query.resolve(mouse,Input.is_key_pressed(KEY_SHIFT),Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_ALT),true)
	var density=maxf(.1,float(get_window().size.y)/size.y)
	var box=box_for(id,mouse,density,Time.get_ticks_msec()-press_at)
	point=mouse
	if !drawn or id!=kind or box!=screen_box:
		kind=id
		screen_box=box
		drawn=true
		queue_redraw()

func _draw():
	if drawn and art:
		draw_texture_rect_region(art.texture,screen_box,art.cells[kind])
