extends Control

# The one settings screen. The title and the pause menu open this same page:
# same pages, same order, same rows. Every change counts at once and is saved
# by itself. A look that needs a new world stays in the list during a match,
# greyed out with the reason.
const Looks=preload("res://looks.gd")
const NAMES=["sound","display","controls","game","looks"]
const SOUND=0
const CONTROLS=2
const LOOKS=4
const FIELDS=[
	["sound_gain","music_gain","effects_gain","voice_gain"],
	["fullscreen","resolution","quality","vsync","brightness","meadow"],
	["pan","invert","keys"],
	["speed","autosave","shake","calm"],
	[]]
const LABELS=[
	["Master volume","Music","Effects and weather","Voices"],
	["Fullscreen","Resolution","Graphics quality","Vertical sync","Brightness","Grass"],
	["Camera speed","Invert zoom","All keys and orders"],
	["Game speed","Autosave","Camera shake","Reduce motion"],
	[]]
const RANGE={"brightness":[.7,1.3],"pan":[.5,2.]}
const SHORTCUTS={"sound_gain":"M","fullscreen":"F11"}
const STEP=.05
var h
var g
var tab=0
var grab=""
var banner=""
var sample
var sample_number=0
# The Looks page lists rows as they stand, so a look added anywhere in the
# game appears here without extra work.
const SEEN=6
const PITCH=50.
var look_top=0
var rows=Looks.ROWS
var usual={}

func _init(hud):
	h=hud
	g=h.game
	visible=false
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	sample=AudioStreamPlayer.new()
	add_child(sample)

func enter():
	look_top=0
	usual=Looks.defaults()
	visible=true
	choose_tab(SOUND)

func dismiss():
	sample.stop()
	visible=false
	grab=""
	g.mixbus.audition=false
	Looks.peek=false

func _process(_dt):
	if !visible:return
	if h.book.page!="settings":
		dismiss()
		return
	g.mixbus.audition=tab==SOUND
	if grab!="":slide(g.cursor)
	# Hold C to see the menus and other live looks as they were in build 44.
	var held=tab==LOOKS and Input.is_physical_key_pressed(KEY_C)
	if held!=Looks.peek:
		Looks.peek=held
		h.queue_redraw()
	if sample.playing:sample.volume_linear=sample_level()

func sample_level():
	return .0 if g.mixbus.muted else g.mixbus.vol*g.mixbus.talk*.8

func slides(id):
	return RANGE.has(id) or id.ends_with("_gain")

func track_of(id):
	return id.trim_suffix("_gain")

# Slider position from 0 to 1.
func factor(id):
	if id.ends_with("_gain"):return g.settings.place(track_of(id))
	var lim=RANGE[id]
	return clampf(inverse_lerp(lim[0],lim[1],g.settings.snapshot()[id]),0.,1.)

func set_factor(id,to):
	if id.ends_with("_gain"):g.settings.set_place(track_of(id),snappedf(to,.01))
	else:g.settings.commit({id:snappedf(lerpf(RANGE[id][0],RANGE[id][1],to),.01)},false)
	banner=""
	h.queue_redraw()

func value(id):
	if id=="sound_gain" and g.mixbus.muted:return "Muted"
	return g.settings.value(id)

func track_for(row):
	return Rect2(row.end.x-305,row.get_center().y-4,216,8)

func row_note(id):
	if id=="autosave":return "30 s, then every 90 s" if g.stage_index>=0 else "Every 3 minutes"
	return ""

func row_control(id,caption,r):
	var menu=h.stone.glass
	var name0="set_"+id
	var hot=grab==id if grab!="" else menu.hot_at(name0,r)
	var lit=menu.light(name0,hot)
	h.buttons.append([name0,r])
	menu.row(r,lit)
	var y=r.get_center().y
	var sound=id.ends_with("_gain")
	h.rect(r.position.x+6-(44 if sound else 0),r.end.y+2,r.size.x-12+(44 if sound else 0),1,Color(h.BRASS,.24))
	if sound:speaker(track_of(id),Rect2(r.position.x-44,r.position.y,42,r.size.y))
	var left=r.position.x+(8 if sound else 14)
	h.label(h.strong,caption,left,y+6,18,h.PALE,0,234)
	var key0=SHORTCUTS.get(id,"")
	if key0!="":menu.keycap(Vector2(left+h.width(h.strong,caption,18)+36.,y),key0,42.,lit)
	var silent=sound and factor(id)<=.0
	if slides(id):
		menu.slider(track_for(r),factor(id),lit)
		h.label(h.strong,value(id),r.end.x-14,y+6,18,menu.FAINT if silent else (h.HONEY if hot else h.PALE),2,68)
		return
	h.label(h.font,row_note(id),r.end.x-150,y+6,15,menu.FAINT,2,190)
	var txt="Open" if id=="keys" else value(id)
	if txt in ["On","Off"]:
		menu.toggle(id,Rect2(r.end.x-126,y-20,132,40),txt,lit)
		return
	var b=stepper(r)
	menu.plate(b,lit)
	h.label(h.strong,txt,b.get_center().x,y+6,18,menu.SEA,1,146)
	for side in ([1] if id=="keys" else [-1,1]):menu.pointer(Vector2(b.get_center().x+side*88,y),side,h.HONEY if hot else h.BRASS)

func stepper(r):
	return Rect2(r.end.x-218,r.get_center().y-20,208,40)

# Mutes one track and brings its last level back.
func speaker(track,r):
	var menu=h.stone.glass
	var name0="mute_"+track
	var lit=menu.light(name0,grab=="" and menu.hot_at(name0,r))
	h.buttons.append([name0,r])
	menu.row(r,lit)
	var on=g.settings.place(track)>.0
	menu.insignia("sound" if on else "silent",r.get_center(),(menu.GOLD if on else menu.FAINT).lerp(menu.LIGHT,lit))

func tag():
	return "settings/"+NAMES[tab]

func page(x,y):
	var menu=h.stone.glass
	var top=y-325.
	menu.shell(Rect2(x-332,top,664,650))
	menu.carve(h.face,"Settings",x,top+78,42,h.PALE,1)
	for i in NAMES.size():
		menu.tab("prefs_"+NAMES[i],Rect2(x-281+i*113,top+108,110,43),NAMES[i].capitalize(),tab==i)
	if tab==LOOKS:look_page(x,top)
	var pitch=55 if FIELDS[tab].size()>4 else 60
	for i in FIELDS[tab].size():
		var id=FIELDS[tab][i]
		var inset=44 if id.ends_with("_gain") else 0
		row_control(id,LABELS[tab][i],Rect2(x-281+inset,top+170+i*pitch,562-inset,pitch-5))
	if tab==CONTROLS:
		h.pause.key_table(x-266,top+384)
	var note=hint()
	var lines=h.wrap_words(h.font,note,16,548.)
	for i in mini(2,lines.size()):h.label(h.font,lines[i],x,top+(543 if lines.size()>1 else 552)+i*20,16,menu.FAINT if banner=="" else h.SHELL,1,556)
	menu.command("back",Rect2(x-281,top+580,562,45),"back","Back","Esc",true)
	if h.book.focus>=0 and h.book.focus<h.buttons.size():
		menu.focus(h.buttons[h.book.focus][1],1.)

func hint():
	if banner!="":return banner
	if !g.settings.warning.is_empty():return "Settings are in memory only. "+g.settings.warning
	match tab:
		SOUND:
			if g.mixbus.muted:return "All sound is muted. Press M or move the master volume to hear it again."
			return "Drag a slider, turn the wheel over it or use the arrow keys."
		LOOKS:return look_hint()
	if g.settings.calm and NAMES[tab]=="game":return "Reduce motion keeps the fades and leaves out shake and slides."
	return "Every change is saved by itself."

# --- Looks -----------------------------------------------------------------

func look_ids():
	return rows.keys()

func look_limit():
	return maxi(0,look_ids().size()-SEEN)

func look_scroll(by):
	var before=look_top
	look_top=clampi(look_top+by,0,look_limit())
	h.queue_redraw()
	return look_top!=before

func look_count():
	var n=0
	for id in rows:
		if Looks.snapshot().get(id,false):n+=1
	return n

# A running match keeps the looks its world was made with.
func look_locked(id):
	return g.state!="menu" and Looks.when(id)!="live"

func set_looks(choice):
	banner="" if Looks.save_all(choice) else "Looks changed for now, but the choice could not be saved."
	h.queue_redraw()

func all_looks(on):
	var choice=Looks.snapshot()
	for id in choice:choice[id]=on
	return choice

# One line for a row: the longest part that ends at a comma or a stop, or else
# cut at a word. The full sentence shows below the list.
func clipped(t,size0,room):
	if h.width(h.font,t,size0)<=room:return t
	var part=""
	for i in t.length()-1:
		if t[i] in ",;:." and t[i+1]==" ":
			var piece=t.left(i)
			if h.width(h.font,piece,size0)>room:break
			part=piece
	if part!="" and h.width(h.font,part,size0)>=room*.45:return part
	var words=t.split(" ",false)
	while words.size()>1:
		words.remove_at(words.size()-1)
		var short0=" ".join(words).trim_suffix(".").trim_suffix(",")+"..."
		if h.width(h.font,short0,size0)<=room:return short0
	return words[0]

func look_row(id,r):
	var menu=h.stone.glass
	var row=rows[id]
	var name0="look_"+id
	var locked=look_locked(id)
	var lit=menu.light(name0,grab=="" and menu.hot_at(name0,r))
	h.buttons.append([name0,r])
	menu.row(r,.0 if locked else lit)
	h.rect(r.position.x+6,r.end.y+1,r.size.x-12,1,Color(h.BRASS,.24))
	h.label(h.strong,row[0],r.position.x+14,r.position.y+20,17,menu.FAINT.darkened(.25) if locked else h.PALE,0,350)
	h.label(h.font,clipped(row[1],15,372.),r.position.x+14,r.position.y+40,15,menu.FAINT.darkened(.25) if locked else menu.FAINT,0,374)
	var txt="On" if Looks.snapshot().get(id,false) else "Off"
	if locked:
		h.label(h.strong,txt,r.end.x-14,r.position.y+20,17,menu.FAINT.darkened(.25),2,120)
		h.label(h.font,"Main menu only",r.end.x-14,r.position.y+40,15,menu.FAINT.darkened(.1),2,130)
	else:menu.toggle(name0,Rect2(r.end.x-126,r.position.y+4,132,38),txt,lit)

func look_bar():
	return Rect2(roundf(h.size.x*.5)+271,roundf(h.size.y*.5)-325.+214,10,PITCH*SEEN-6)

func look_page(x,top):
	var menu=h.stone.glass
	var ids=look_ids()
	h.label(h.strong,"%d of %d on"%[look_count(),ids.size()],x-267,top+191,17,h.HONEY,0,130)
	var now=Looks.snapshot()
	for i in 3:
		var r=Rect2(x-126+i*137,top+166,133,38)
		var id=["looks_usual","looks_new","looks_44"][i]
		var caption=["Standard","All new","Build 44"][i]
		if g.state=="menu":
			menu.tab(id,r,caption,now==[usual,all_looks(true),all_looks(false)][i])
			continue
		h.buttons.append([id,r])
		menu.plate(r,.0,false,false)
		h.label(menu.carved,caption,r.get_center().x,r.get_center().y+6,18,menu.FAINT.darkened(.25),1,120)
	look_top=clampi(look_top,0,look_limit())
	var more=look_limit()>0
	for i in mini(SEEN,ids.size()):
		look_row(ids[look_top+i],Rect2(x-281,top+214+i*PITCH,544 if more else 562,PITCH-4))
	if more:
		var bar=look_bar()
		menu.well(bar.grow(1))
		var part=bar
		part.size.y=maxf(34.,bar.size.y*SEEN/ids.size())
		part.position.y+=(bar.size.y-part.size.y)*look_top/float(look_limit())
		menu.plate(part,.7 if grab=="look_bar" else .0)

# The full sentence of a look and when it takes effect.
func look_line(id):
	var late={"world":" Changes with the next match.","restart":" Changes after a restart of the game."}.get(Looks.when(id),"")
	if look_locked(id):late=" Only from the main menu."
	return str(rows[id][1]).trim_suffix(".")+"."+late

func look_hint():
	for i in h.buttons.size():
		var id=h.buttons[i][0].trim_prefix("look_")
		if !(i==h.book.focus if h.book.focus>=0 else h.buttons[i][1].has_point(h.cursor)):continue
		if rows.has(id):return look_line(id)
		if id.begins_with("looks_") and g.state!="menu":return "All looks together change only from the main menu."
	if g.state!="menu":return "Grey looks belong to the world and change only from the main menu."
	return "Turn a look off to see it as in build 44. Hold C to compare the menus."

# --- Mouse and keys --------------------------------------------------------

func refresh():
	h.book.focus=-1
	h.buttons.clear()
	h.queue_redraw()

func choose_tab(index):
	grab=""
	banner=""
	sample.stop()
	tab=index
	refresh()

func slide(p):
	if grab=="look_bar":
		var bar=look_bar()
		look_top=clampi(roundi((p.y-bar.position.y-17.)/(bar.size.y-34.)*look_limit()),0,look_limit())
		h.queue_redraw()
		return
	var row=h.button_at("set_"+grab)
	if !row.has_area():return
	var slot=track_for(row)
	set_factor(grab,clampf((p.x-slot.position.x)/slot.size.x,0.,1.))

# One step of 5 % to the next round number.
func nudge(id,dir):
	var lim=RANGE.get(id,[0.,1.])
	var at=lerpf(lim[0],lim[1],factor(id))/STEP
	at=(floorf(at+.01)+1. if dir>0 else ceilf(at-.01)-1.)*STEP
	set_factor(id,clampf(inverse_lerp(lim[0],lim[1],at),0.,1.))
	preview(id)

# Music and the master level are heard while they move. Effects and voices
# answer with one short sound.
func preview(id):
	if id=="effects_gain":g.mixbus.fx("clash",.7,.05)
	elif id=="voice_gain" and !sample.playing and sample_level()>.0:
		sample.stream=load("res://sound/say_"+["ready1","move1","guardian5"][sample_number%3]+".ogg")
		sample_number+=1
		sample.volume_linear=sample_level()
		sample.play()

func change(id,dir):
	if id=="keys":
		h.book.look_up_keys()
		return
	if id=="fullscreen":g.settings.toggle(id)
	else:
		var values=g.settings.choices(id)
		var now=g.settings.snapshot()[id]
		var next=values[posmod(values.find(now)+dir,values.size())]
		banner="" if g.settings.commit({id:next},false) else g.settings.warning
	h.queue_redraw()

func activate(id,dir=1):
	if id=="back":
		g.mixbus.fx("click",.36)
		h.book.leave()
		return
	if id.begins_with("set_"):
		id=id.trim_prefix("set_")
		if !slides(id):
			change(id,-1 if dir<0 else 1)
			g.mixbus.fx("click",.36)
		elif dir!=0:nudge(id,dir)
		# Enter on a sound row does what its speaker does.
		elif id.ends_with("_gain"):g.settings.toggle(track_of(id))
		return
	if id.begins_with("look") and g.state!="menu" and Looks.when(id.trim_prefix("look_"))!="live":
		g.mixbus.fx("miss",.3)
		return
	g.mixbus.fx("click",.36)
	if id.begins_with("prefs_"):choose_tab(NAMES.find(id.trim_prefix("prefs_")))
	elif id.begins_with("mute_"):g.settings.toggle(id.trim_prefix("mute_"))
	elif id=="looks_usual":set_looks(usual)
	elif id=="looks_new":set_looks(all_looks(true))
	elif id=="looks_44":set_looks(all_looks(false))
	elif id.begins_with("look_"):
		var key0=id.trim_prefix("look_")
		set_looks({key0:!Looks.snapshot().get(key0,false)})

func click(p,b):
	if b==MOUSE_BUTTON_RIGHT:
		activate("back")
		return
	var wheel=b in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]
	if !wheel and b!=MOUSE_BUTTON_LEFT:return
	h.book.focus=-1
	if tab==LOOKS:
		if wheel:
			look_scroll(-1 if b==MOUSE_BUTTON_WHEEL_UP else 1)
			return
		if look_limit()>0 and look_bar().grow(3).has_point(p):
			grab="look_bar"
			slide(p)
			return
	for pair in h.buttons:
		if !pair[1].has_point(p):continue
		var id=pair[0]
		var key0=id.trim_prefix("set_")
		if slides(key0):
			if wheel:nudge(key0,1 if b==MOUSE_BUTTON_WHEEL_UP else -1)
			elif track_for(pair[1]).grow_individual(12,20,12,20).has_point(p):
				grab=key0
				slide(p)
		elif !wheel:activate(id,-1 if id.begins_with("set_") and stepper(pair[1]).has_point(p) and p.x<stepper(pair[1]).get_center().x else 1)
		return

func release(p):
	if grab=="":return
	slide(p)
	preview(grab)
	grab=""

# What the arrow keys walk through: the open page, its rows, then Back. The
# other pages are reached with left and right, the speakers with Enter.
func stops():
	var out=[]
	for i in h.buttons.size():
		var id=h.buttons[i][0]
		if !id.begins_with("mute_") and (!id.begins_with("prefs_") or id=="prefs_"+NAMES[tab]):out.append(i)
	return out

func key(e):
	var code=e.keycode
	if code==KEY_ESCAPE:
		activate("back")
		return true
	if code==KEY_M:
		g.settings.toggle("sound")
		return true
	var walk=stops()
	if walk.is_empty():return true
	var n=walk.size()
	var at=walk.find(h.book.focus)
	var id=h.buttons[walk[at]][0] if at>=0 else ""
	if code in [KEY_LEFT,KEY_RIGHT]:
		var d=-1 if code==KEY_LEFT else 1
		if id.begins_with("set_"):
			activate(id,d)
			return true
		if id=="" or id.begins_with("prefs_"):
			g.mixbus.fx("click",.17)
			choose_tab(posmod(tab+d,NAMES.size()))
			h.book.focus=tab
			h.book.keyboard_at=g.cursor
			return true
	if tab==LOOKS and look_key(code,h.book.focus):return true
	if code in [KEY_DOWN,KEY_TAB,KEY_UP,KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END]:
		var d=-1 if code in [KEY_UP,KEY_LEFT] or (code==KEY_TAB and e.shift_pressed) else 1
		at=(0 if d>0 else n-1) if at<0 else posmod(at+d,n)
		if code==KEY_HOME:at=0
		if code==KEY_END:at=n-1
		h.book.focus=walk[at]
		h.book.keyboard_at=g.cursor
		h.queue_redraw()
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and id!="":activate(id,0)
	return true

# The list moves under the focus: the last visible row stays focused while
# the next look scrolls in. Tab and Shift+Tab leave the list as usual.
func look_key(code,at):
	var first=-1
	var last=-1
	for i in h.buttons.size():
		if h.buttons[i][0].begins_with("look_"):
			if first<0:first=i
			last=i
	if first<0:return false
	var step=0
	if code==KEY_DOWN and at==last:step=1
	elif code==KEY_UP and at==first:step=-1
	elif code==KEY_PAGEDOWN:step=SEEN
	elif code==KEY_PAGEUP:step=-SEEN
	elif code in [KEY_HOME,KEY_END] and at>=first and at<=last:step=-look_ids().size() if code==KEY_HOME else look_ids().size()
	if step==0:return false
	h.book.keyboard_at=g.cursor
	var moved=look_scroll(step)
	if absi(step)>1:
		h.book.focus=last if step>0 and !moved or code==KEY_END else (first if step<0 else clampi(at,first,last))
		return true
	return moved
