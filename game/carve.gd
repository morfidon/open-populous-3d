extends "res://goldwork.gd"
# One material language for the interface: hammered gold for frames, carved
# walnut for the rail, slate for wells and field strips, plum cloth for "you
# are here" and parchment for anything that is read. Every part is a region
# of one baked sheet, so a whole panel draws in a few batches.
#   Build 45 look, chosen with Looks.on("panel"). goldwork.gd stays as build 44.
const SHEET=preload("res://ui/carve.png")
const AT=preload("res://carve_map.gd").AT
const ALIKE=preload("res://sigils.gd").ALIKE
const BONE=Color("f3e6c6")
const HONEY=Color("e9c173")
const QUIET=Color("c6b190")
const STONE=Color("b9b8a8")
const TROUBLE=Color("ffa07c")
const INK=Color("2a1b10")
const SOFT_INK=Color("5c3d22")
const DEEP=Color("0b0604")
# Health reads the same in the rail and over a roof: green, amber, ember.
const LEAF=Color("86c64a")
const AMBER=Color("eeb04a")
const EMBER=Color("e8552e")
const LIGHTBLUE=Color("4fb8f2")
const RIVAL=Color("ef5a3c")
# Text roles: [font, size]. Fonts live on the HUD so every panel shares them.
const ROLES={"hero":["carved",56],"title":["carved",40],"head":["carved",24],"tab":["carved",17],"value":["carved",18],"label":["carved",15],"cost":["carved",14],"over":["carved",13],"body":["hand",17],"note":["font",15]}
var eased={}
var eased_at={}

# The sheet replaces the plates that build 44 painted at start-up.
func build():
	gate_atlas=gate_faces()
	faces.enamel=ramp([Color("fffbe5"),Color("cee9e9"),Color("809698")])
	faces.trough=faces.enamel
	picks=chip()

func type(role):
	var row=ROLES.get(role,ROLES.label)
	return {"font":h.get(row[0]),"size":row[1],"spacing":1.5 if role=="over" else 0.}
# Real-time easing shared by every panel. It keeps running while paused.
func ease_to(id,target,rate=11.):
	var now=Time.get_ticks_msec()
	var value=eased.get(id,target)
	var dt=clampf((now-eased_at.get(id,now))*.001,.0,.1)
	value=lerpf(value,target,1.-exp(-rate*dt))
	if absf(value-target)<.004:value=target
	eased[id]=value
	eased_at[id]=now
	return value

func sprite(id,pos,tint=Color.WHITE,scale0=1.):
	var a=AT[id]
	h.brush.draw_texture_rect_region(SHEET,Rect2(pos-a[1]*scale0*.5,a[1]*scale0),a[0],tint)
func stretch(id,r,tint=Color.WHITE):
	h.brush.draw_texture_rect_region(SHEET,r,AT[id][0],tint)
# Nine pieces with fixed corners, three when the height is the drawn one.
func plate(id,r,tint=Color.WHITE,margin=-1.):
	slices(h.brush,id,r,tint,margin)
static func slices(on,id,r,tint=Color.WHITE,margin=-1.):
	var a=AT[id]
	var src=a[0]
	var k=src.size.x/a[1].x
	var m=a[2] if margin<0. else margin
	m=minf(m,minf(r.size.x*.5,maxf(m if r.size.y>=a[1].y else .0,r.size.y*.5)))
	var sm=a[2]*k
	var xs=[r.position.x,r.position.x+m,r.end.x-m]
	var ws=[m,r.size.x-2.*m,m]
	var sx=[src.position.x,src.position.x+sm,src.end.x-sm]
	var sw=[sm,src.size.x-2.*sm,sm]
	if absf(r.size.y-a[1].y)<=6.:
		for i in 3:
			if ws[i]>.01:on.draw_texture_rect_region(SHEET,Rect2(xs[i],r.position.y,ws[i],r.size.y),Rect2(sx[i],src.position.y,sw[i],src.size.y),tint)
		return
	var ys=[r.position.y,r.position.y+m,r.end.y-m]
	var hs=[m,r.size.y-2.*m,m]
	var sy=[src.position.y,src.position.y+sm,src.end.y-sm]
	var sh=[sm,src.size.y-2.*sm,sm]
	# In a frame lower than the drawn one, squeezing the whole side rail into a
	# few points smeared its gold. The rail shows a piece of itself instead; the
	# fill beside it keeps its full shading.
	var low=hs[1]>.01 and hs[1]*k<sh[1] and m>1.
	if low:
		var cut=Vector2(sy[1]+(sh[1]-hs[1]*k)*.5,hs[1]*k)
		for i in [0,2]:
			var rail=m*.6
			var inner=m-rail
			var part=sm/m
			on.draw_texture_rect_region(SHEET,Rect2(xs[i]+(inner if i else .0),ys[1],rail,hs[1]),Rect2(sx[i]+(inner*part if i else .0),cut.x,rail*part,cut.y),tint)
			on.draw_texture_rect_region(SHEET,Rect2(xs[i]+(.0 if i else rail),ys[1],inner,hs[1]),Rect2(sx[i]+(.0 if i else rail*part),sy[1],inner*part,sh[1]),tint)
	for j in 3:
		for i in 3:
			if low and j==1 and i!=1:continue
			if ws[i]>.01 and hs[j]>.01:on.draw_texture_rect_region(SHEET,Rect2(xs[i],ys[j],ws[i],hs[j]),Rect2(sx[i],sy[j],sw[i],sh[j]),tint)
# A cropped piece of cloudy material, never a stretched one.
static func fill(on,id,r,tint=Color.WHITE):
	var src=AT[id][0]
	var size0=Vector2(minf(r.size.x,src.size.x),minf(r.size.y,src.size.y))
	on.draw_texture_rect_region(SHEET,r,Rect2(src.position,size0),tint)
# kind: slate, parchment, walnut. weight: 0 hairline, 2 heavy frame.
static func sheet(on,r,kind="slate",weight=0,tint=Color.WHITE,drop=1.):
	var mat={"slate":"m_slate","parchment":"m_paper","walnut":"m_wood"}[kind]
	var soft=Color(1,1,1,tint.a*drop)
	slices(on,"drop",r.grow(9.),soft)
	var c=8. if weight==2 else 5.
	fill(on,mat,Rect2(r.position+Vector2(1,c),r.size-Vector2(2,2.*c)),tint)
	var src=AT[mat][0]
	for y in [r.position.y+1.,r.end.y-c]:
		on.draw_texture_rect_region(SHEET,Rect2(r.position.x+c,y,r.size.x-2.*c,c-1.),Rect2(src.position+Vector2(c,.0 if y<r.get_center().y else minf(r.size.y,src.size.y)-c),Vector2(minf(r.size.x-2.*c,src.size.x-c),c-1.)),tint)
	# Bevelled corners, so no gap shows between the fill and the rim.
	var sheet_size=SHEET.get_size()
	for i in 4:
		var inner=Vector2(r.position.x+c if i%2==0 else r.end.x-c,r.position.y+c if i<2 else r.end.y-c)
		var out=Vector2(-1. if i%2==0 else 1.,-1. if i<2 else 1.)*(c-1.)
		var uv=src.position+Vector2(c,c)
		on.draw_colored_polygon(PackedVector2Array([inner,inner+Vector2(out.x,0),inner+Vector2(0,out.y)]),tint,PackedVector2Array([uv/sheet_size,(uv+Vector2(out.x,0))/sheet_size,(uv+Vector2(0,out.y))/sheet_size]),SHEET)
	if weight==2:slices(on,"bold",r.grow(12.),tint)
	elif kind=="parchment":slices(on,"leaf",r.grow(9.),tint)
	else:slices(on,"hair",r.grow(9.),tint)
func panel(r,kind="slate",alpha=1.):
	sheet(h.brush,r,kind,0,Color(1,1,1,alpha))
func frame(r,weight=1):
	if weight==2:plate("bold",r.grow(12.))
	else:plate("hair",r.grow(9.))
func well(r):
	plate("trough",r)
func button(r,state={},primary=false):
	var hot=state.get("hot",.0)
	var down=state.get("down",.0)
	var off=state.get("off",.0)
	var box=Rect2(r.position+Vector2(0,1.6*down-.6*hot),r.size).grow(4.)
	var tint=Color.WHITE.lerp(Color("8f8f8f"),off*.8)
	plate("btn_gold" if primary else state.get("face","btn"),box,tint*seal_tint)
	if hot>.0:plate("wash",box.grow(-6.),Color(1.,.92,.72,.17*hot))
	if down>.0:plate("wash",box.grow(-6.),Color(.05,.02,.0,.34*down))
	return box.get_center()
func icon(id,centre,size0,tint=Color.WHITE):
	id=ALIKE.get(id,id)
	for prefix in ["s_","i_"]:
		if AT.has(prefix+id):
			sprite(prefix+id,centre,tint,size0/32.)
			return true
	return false
func grey(id,centre,size0,tint=Color.WHITE):
	id=ALIKE.get(id,id)
	if !AT.has("g_"+id):return icon(id,centre,size0,tint*Color(.6,.62,.64))
	sprite("g_"+id,centre,tint,size0/32.)
	return true
func lock(centre,size0=13.,tint=Color.WHITE):sprite("i_lock",centre,tint,size0/32.)
func key_width(text):return maxf(20.,ceilf(h.width(h.strong,text,13))+12.)
func key(centre,text,tint=Color.WHITE):
	var w=key_width(text)
	plate("keycap",Rect2(centre-Vector2(w*.5,11.),Vector2(w,22.)),tint)
	h.label(h.strong,text,centre.x,centre.y+4.,13,Color(INK,tint.a),1)
	return w
# A sunk trough with a rounded enamel fill. y is the top of the fill.
func meter(r,value,tone,tail=.0,preview=Vector2.ZERO):
	plate("trough",Rect2(r.position.x-3.,r.position.y-3.5,r.size.x+6.,r.size.y+7.),rim_tint)
	var full=r.size.x
	if tail>value:h.brush.draw_rect(Rect2(r.position.x+maxf(.0,value*full-3.),r.position.y+1.,(tail-value)*full+3.,r.size.y-2.),Color("f3753c")*paint_tint)
	if value*full>=1.:plate("fill",Rect2(r.position.x,r.position.y,maxf(4.,value*full),r.size.y),tone*paint_tint,minf(4.,value*full*.5))
	if preview.y>preview.x:
		plate("fill",Rect2(r.position.x+preview.x*full,r.position.y,(preview.y-preview.x)*full,r.size.y),Color("ffd66a")*paint_tint,2.)
		h.brush.draw_rect(Rect2(r.position.x+preview.x*full-1.,r.position.y-1.,2.,r.size.y+2.),DEEP)

# ---- the build 44 names, redrawn, so every caller keeps working
func daylight(climate,dt,reset):
	super.daylight(climate,dt,reset)
	face_tint=Color.WHITE.lerp(Color("a98f86"),shade)
	rim_tint=Color.WHITE.lerp(Color("c9ae98"),shade)
	seal_tint=Color.WHITE.lerp(Color("cdbcb0"),shade)
	paint_tint=Color.WHITE.lerp(Color("e6dedb"),shade)
	plum_tint=Color.WHITE.lerp(Color("cfc3cc"),shade)
	map_tint=Color.WHITE.lerp(Color("e4e4e2"),shade)
func note(r,anchor,alpha):
	var tint=Color.WHITE.lerp(Color("e8d8c0"),shade*.84)
	tint.a=alpha
	sheet(h.brush,r,"parchment",0,tint)
	var joint=Vector2(r.position.x,clampf(anchor,r.position.y+16.,r.end.y-16.))
	h.brush.draw_colored_polygon(PackedVector2Array([joint+Vector2(1.5,-8),joint+Vector2(-7.*alpha,0),joint+Vector2(1.5,8)]),Color("5a3c1c")*tint)
	h.brush.draw_colored_polygon(PackedVector2Array([joint+Vector2(2.5,-6),joint+Vector2(-5.*alpha,0),joint+Vector2(2.5,6)]),Color("e2cf9f")*tint)
func seam(y):stretch("seam",Rect2(0,y-7.,229,14),rim_tint)
func backing(extra):
	var bottom=900.+extra
	var src=AT.column[0]
	h.brush.draw_texture_rect_region(SHEET,Rect2(0,0,241,bottom),Rect2(src.position,Vector2(src.size.x,minf(src.size.y,bottom*2.))),face_tint)
	# Cards on Build and Train start above the spell subpages.
	var tray=393. if h.game.page_index in h.rail.MAGIC else 367.
	stretch("tray",Rect2(8,tray,213,631.-tray),face_tint)
	for y in [155.,330.,816.+extra]:seam(y)
	stretch("cap",Rect2(0,0,229,12),rim_tint)
	stretch("foot",Rect2(0,bottom-12.,229,12),rim_tint)
func map_lip():stretch("mapframe",Rect2(5,4,221,154),rim_tint)
func ribbon():
	seam(631)
	seam(674)
	stretch("ribbon",Rect2(8,633,213,39),Color.WHITE.lerp(plum_tint,.8))
func stud(r,active,down=0.,hot=0.):
	var at0=button(Rect2(r.position,r.size),{"hot":maxf(hot,.6 if active else .0),"down":down})
	return at0
