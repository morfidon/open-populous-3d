extends Control

# Input for the front page. The title, its keyboard focus ring and all
# clickable bounds are painted by the HUD in one coordinate system.
var h
var g
var prefs
const Looks=preload("res://looks.gd")
# Two complete kits draw the same menus. The Looks page swaps them live.
var kits={}
var glass:
	get:
		var file="res://slate.gd" if Looks.on("ui_menus") else "res://sea_glass.gd"
		if !kits.has(file):kits[file]=load(file).new(h)
		return kits[file]
var hover=""

func _init(hud):
	h=hud
	g=h.game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	prefs=preload("res://stone_options.gd").new(h)
	add_child(prefs)

func at(p):
	for pair in h.buttons:
		if pair[1].has_point(p):return pair[0]
	return ""

func check_pointer(p):
	var book=h.book
	if book.menu_focus=="" or book.menu_state!="menu":return
	var distance2=book.menu_pointer.distance_squared_to(p)
	if distance2==0.:return
	# A stationary pointer never takes focus away from the keyboard.
	# Once it crosses a row boundary, track exactly the painted rows,
	# leaving the gutters unlit. Do not retain Exit over empty space.
	var over=at(p)
	if over==book.menu_focus:return
	if over!="" or book.menu_focus=="exit":
		book.menu_focus=""
		return
	if distance2<=16. and at(book.menu_pointer)=="":return
	var area=Rect2()
	for pair in h.buttons:
		area=area.merge(pair[1]) if area.has_area() else pair[1]
	if area.has_point(p):book.menu_focus=""

func hot(id,bounds):
	var active=h.book.menu_focus==id if h.book.menu_focus!="" else bounds.has_point(h.cursor)
	if active:hover=id
	return active

func key(e):
	if g.state!="menu" or g.booting:return false
	if h.book.showing():return false
	if e.ctrl_pressed or e.alt_pressed or e.meta_pressed:return false
	var code=e.keycode
	if code==KEY_ESCAPE:
		h.book.reset_menu()
		return true
	if code not in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:return false
	check_pointer(g.cursor)
	var id=h.book.menu_focus if h.book.menu_state=="menu" else ""
	if id=="":id=at(g.cursor)
	if id=="":id="campaign" if h.campaign.available() else ("play" if g.store_id[0]!="" else "find")
	var where=h.button_at(id)
	if where.has_area():
		h.press(where.get_center(),MOUSE_BUTTON_LEFT)
	elif id=="campaign":
		h.campaign.click_sound()
		h.campaign.open()
	elif id=="find":g.pick_dir()
	elif id=="play":g.expedition=false;g.begin()
	return true
