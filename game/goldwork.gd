extends RefCounted

# A continuous beaten-gold case. The tapered rails, polished faces and
# rounded lozenges are made only once, then drawn with the rest of the HUD.
const PLUM=Color("461932")
const RIM=Color("431303")
const GLINT=Color("fff698")
const HALF=Vector2(35.,37.5)
const PAD=Vector2(2.,2.)
const BOUNDS=Vector2(74.,84.)
# The tip-to-tip pitch is 69. Leave gold visible between adjacent seals
# even when a raised one is under the pointer. The hit cells stay full.
const SCALE=.968
var h
var deep=PLUM
var faces={}
var bright
var charged
var trim
var rail
var picks
var shade=.0
var face_tint=Color.WHITE
var rim_tint=Color.WHITE
var seal_tint=Color.WHITE
var paint_tint=Color.WHITE
var plum_tint=Color.WHITE
var map_tint=Color.WHITE
var button_plate
var gate_atlas
var miters=[]
var edge_strip
var bottom_strip
var foot
var chamfers=[]
var rail_strip

func _init(hud):
	h=hud
	build()
func build():
	rail=metal()
	picks=chip()
	trim=case_edge()
	foot=ramp(bottom_strip)
	button_plate=stud_face()
	gate_atlas=gate_faces()
	bake()
	for upper in [true,false]:
		for left in [true,false]:
			miters.append(corner(left,upper))
			chamfers.append(shoulder_face(left,upper))
	rail_strip=null
	edge_strip=null
	bottom_strip=null
	faces.panel=leaf(Color("ffda66"),Color("fab529"))
	faces.shelf=leaf(Color("ffd04b"),Color("faad11"))
	faces.plinth=leaf(Color("ffd458"),Color("fbb526"))
	faces.stand=leaf(Color("ffcb36"),Color("f5a20b"))
	faces.ribbon=leaf(Color("42192f"),Color("492138"))
	faces.tab=ramp([Color("ffca45"),Color("ffbd1a"),Color("ffb713"),Color("ffaa0b")])
	faces.dark=ramp([Color("702c49"),Color("58203c"),Color("43142d"),Color("37102a")])
	faces.trough=ramp([Color("ce7810"),Color("541a06"),Color("461117"),Color("612119"),Color("832d13"),Color("803104"),Color("ffdd64"),Color("ffef86")])
	faces.enamel=ramp([Color("fffbe5"),Color("eae8d7"),Color("e4eedf"),Color("cee9e9"),Color("ccd9d7"),Color("abbab4"),Color("809698")])

# Follow the light actually rendered by the sky. A lightning flash or a
# notification never changes this palette. Even a forced preset eases in.
func daylight(climate,dt,reset):
	var target=.0
	if climate:
		var night=clampf(climate.state.x,.0,1.)
		target=night+(.40*clampf(climate.dusk,.0,1.))*(1.-night)
	var response=1.-exp(-3.1*clampf(dt,.0,.068))
	var next=target if reset else lerpf(shade,target,response)
	if absf(next-target)<.0008:next=target
	if next==shade:return
	shade=next
	face_tint=Color.WHITE.lerp(Color("c4ae94"),shade)
	rim_tint=Color.WHITE.lerp(Color("dbb78f"),shade)
	seal_tint=Color.WHITE.lerp(Color("d4bd9f"),shade)
	paint_tint=Color.WHITE.lerp(Color("e7dfd8"),shade)
	plum_tint=Color.WHITE.lerp(Color("d8ccd4"),shade)
	map_tint=Color.WHITE.lerp(Color("e7e5df"),shade)

func ramp(colors):
	var im=Image.create_empty(2,colors.size(),false,Image.FORMAT_RGBA8)
	for y in colors.size():
		im.set_pixel(0,y,colors[y])
		im.set_pixel(1,y,colors[y])
	return ImageTexture.create_from_image(im)

func leaf(core,edge):
	var im=Image.create_empty(72,64,false,Image.FORMAT_RGBA8)
	var rnd=RandomNumberGenerator.new()
	rnd.seed=65083
	for y in 64:
		var t=absf((y-31.5)/32.)
		var brush=rnd.randf_range(-.004,.004)
		var sheen=1.-smoothstep(.0,.54,absf(t-.45))
		for x in 72:
			var u=(x-35.5)/36.
			var c=core.lerp(edge,minf(1.,.86*u*u+.32*t*t))
			# One diffuse reflection, strongest along the upper-left return.
			var v=rnd.randf_range(-.005,.005)+brush+.028*sheen*maxf(.0,-u)
			im.set_pixel(x,y,Color(c.r+v,c.g+v,c.b+v))
	return ImageTexture.create_from_image(im)

func metal():
	var im=Image.create_empty(241,2,false,Image.FORMAT_RGBA8)
	var a=["a6600a","bc720c","dc8c13","e99b12","fff28c","ffdb63","ffbf28","f19c0a","be6106","f7ac14","ffdf64","ffcd3c"]
	var b=["873e06","a65303","c06708","e18f0b","ed9e0a","faba29","ffd164","ffdf73","ffb414","b96108","f5a921","ffcc47"]
	for x in a.size():
		im.fill_rect(Rect2i(x,0,1,2),Color(a[x]))
		im.fill_rect(Rect2i(228-x,0,1,2),Color(b[x]))
	for x in 12:
		im.fill_rect(Rect2i(229+x,0,1,2),Color(Color("3b1808"),.39*pow(1.-x/12.,2.)))
	rail_strip=im
	return ImageTexture.create_from_image(im)
func case_edge():
	edge_strip=[Color("f7ad21"),Color("ffd961"),Color("ffe779"),Color("fff193"),Color("ffda58"),Color("ffbc27"),Color("e98a06"),Color("ffc236"),Color("ffeb83"),Color("fec63e")]
	bottom_strip=[Color("fdb914"),Color("fdc833"),Color("fddc5f"),Color("f2a613"),Color("e99105"),Color("e7950e"),Color("a66004"),Color("8a4e04"),Color("864e04"),Color("7c4803")]
	return ramp(edge_strip)
func chip():
	return ramp([Color(Color("694009"),.42),Color("c17b0b"),Color("a75b08"),Color("ffe36b"),Color("fff594")])

func note(r,anchor,alpha):
	var tint=Color.WHITE.lerp(Color("ebd5af"),shade*.84)
	tint.a=alpha
	h.brush.draw_rect(r.grow(2),Color(Color("3b1005"),.78)*tint)
	h.brush.draw_rect(r,Color("ffe5a0")*tint)
	# Bind the paper to its own row, including when its bottom is clamped.
	var joint=Vector2(r.position.x-1.,clampf(anchor,r.position.y+14.,r.end.y-14.))
	var tab=PackedVector2Array([joint+Vector2(1,-8),joint+Vector2(-6.*alpha,0),joint+Vector2(1,8)])
	h.brush.draw_polyline(tab,Color("55210b")*tint,2.,true)
	h.brush.draw_colored_polygon(tab,Color("ffe5a0")*tint)
	h.rect(joint.x,joint.y-7,1,14,Color("ffe5a0")*tint)

# Euclidean distance to a rounded rhombus. Positions in design points.
# Shared geometry avoids four passes over the texture at startup.
func bevel_distance(u:float,v:float)->float:
	var x=absf(u)
	var y=absf(v)
	var s=clampf(((30.-x)*30.+y*32.)/1924.,.0,1.)
	var d=Vector2(x-30.*(1.-s),y-32.*s).length()
	return (-d if x*32.+y*30.<960. else d)-3.91

func bake():
	var im=Image.create_empty(222,252,false,Image.FORMAT_RGBA8)
	var chosen=Image.create_empty(222,252,false,Image.FORMAT_RGBA8)
	var amber=Color("ffdd75")
	var pale=Color("fff9bd")
	var lower=Color("ffbe37")
	var lip=Color("c86308")
	var silk=Color("70284c")
	var dark=Color("3a102d")
	var seam=Color("d96453")
	var under=Color("531b06")
	var line=Color("421124")
	var sun=Color("ffffd2")
	for y in 252:
		var v=(y+.5)/3.-39.5
		var t=clampf(.5+v/75.,.0,1.)
		var inside=pale.lerp(amber,smoothstep(.03,.61,t)) if t<.61 else amber.lerp(lower,smoothstep(.61,.98,t))
		var burgundy=silk.lerp(dark,smoothstep(.12,.76,t))
		var edge=lip.lerp(sun,smoothstep(-7.,6.,-v))
		var inset=dark.lerp(seam,smoothstep(-6.,6.,-v))
		var shine=Color("fffaa8").lerp(Color("f28c0f"),smoothstep(-2.,12.,v))
		var flank=Color("ffd852").lerp(Color("9e4802"),smoothstep(-2.,8.,v))
		for x in 111:
			var u=37.-(x+.5)/3.
			var d=bevel_distance(u,v)
			var a=Color.TRANSPARENT
			var b=Color.TRANSPARENT
			if d< -3.1:
				a=inside
				b=burgundy
			elif d< -1.6:
				a=edge
				b=inset
			elif d< .40:
				a=under
				b=line if v<.0 else under
				var clear0=smoothstep(-.30,.40,d)
				a.a=1.-clear0*(1. if v<.0 else .44)
				b.a=a.a
			elif v> -9. or d<1.:
				var fall=bevel_distance(u,v-2.7)
				a=Color(under,.42*(1.-smoothstep(-2.,4.7,fall))+.22*(1.-smoothstep(.0,1.3,fall)))
				b=a
			else:continue
			# The broad face is matte. A narrow, asymmetric bevel catches
			# light from the upper left and a secondary reflection below.
			if d< -1.6 and d> -5.9:
				var melt=smoothstep(-5.9,-2.85,d)
				var streak=melt*(1.-smoothstep(-2.95,-1.7,d))
				var right=a.lerp(flank,melt*.52)
				var r_chosen=b.lerp(flank,streak*.54)
				a=a.lerp(shine,melt*.62)
				b=b.lerp(shine,streak*.78)
				im.set_pixel(221-x,y,right)
				chosen.set_pixel(221-x,y,r_chosen)
			else:
				im.set_pixel(221-x,y,a)
				chosen.set_pixel(221-x,y,b)
			im.set_pixel(x,y,a)
			chosen.set_pixel(x,y,b)
	bright=smoothed(im)
	charged=smoothed(chosen)

func seal_scale(down,hot,pane,ready):
	return SCALE*(1.+.023*hot-.036*down-.055*(1.-pane)+.026*ready)
func diamond(center,armed,down,hot,fail,pane,ready):
	var scale0=seal_scale(down,hot,pane,ready)
	var p=center+Vector2(0,2.*down-hot+2.*(1.-pane))
	var tint=Color.WHITE.lerp(Color("ffdaa2"),down*.74).lerp(Color("ff7f53"),fail*.79)
	tint.a=.67+pane*.33
	h.brush.draw_texture_rect(charged if armed else bright,Rect2(p-(HALF+PAD)*scale0,BOUNDS*scale0),false,tint*(plum_tint if armed else seal_tint))
	return p

func plane(id,r,tint=Color.WHITE):
	h.brush.draw_texture_rect(faces[id],r,false,tint*(plum_tint if id in ["dark","ribbon"] else face_tint))
func seam(y):
	h.brush.draw_texture_rect(picks,Rect2(10,y-2,210,5),false,rim_tint)

# A small pair of interlocking shoulders. The profile follows the steps of
# the enamel band. Baking the edge coverage avoids hairline joins at 125%.
func shoulder_face(left,upper):
	var im=Image.create_empty(42,42,false,Image.FORMAT_RGBA8)
	var gold=Color("ffc436")
	var edge=Color("c96b05")
	var light=Color("fff394")
	for y in 42:
		var v=(y+.5)/3. if upper else (41.5-y)/3.
		for x in 42:
			var u=(x+.5)/3. if left else (41.5-x)/3.
			var along=maxf(u,v)
			var across=minf(u,v)
			var ridge=minf(along-7.5,maxf(along-11.65,across-3.05))
			if ridge>.5:continue
			var c=gold.lerp(edge,smoothstep(1.,9.,u+v)*.68)
			c=c.lerp(light,.94*(1.-smoothstep(.0,1.55,absf(ridge+1.6))))
			c=c.lerp(light,.55*(1.-smoothstep(.0,1.65,absf(u-v))))
			im.set_pixel(x,y,Color(c,1.-smoothstep(-.4,.4,ridge)))
	return smoothed(im)
func bevel(x,y,left,upper):
	var i=(0 if upper else 2)+(0 if left else 1)
	h.brush.draw_texture_rect(chamfers[i],Rect2(x if left else x-14,y if upper else y-14,14,14),false,rim_tint)
func shoulders(y,side):
	bevel(9,y,true,side>0)
	bevel(221,y,false,side>0)
func backing(extra):
	var bottom=900.+extra
	h.rect(0,0,229,bottom,Color("ffbd16")*face_tint)
	plane("panel",Rect2(8,155,214,178))
	plane("shelf",Rect2(8,365,214,269))
	plane("plinth",Rect2(8,673,214,145+extra))
	plane("stand",Rect2(8,818+extra,214,75))
	h.brush.draw_texture_rect(rail,Rect2(0,0,241,bottom),false,rim_tint)
	h.brush.draw_texture_rect(trim,Rect2(0,0,229,10),false,rim_tint)
	h.brush.draw_texture_rect(foot,Rect2(0,bottom-10,229,10),false,rim_tint)
	for j in [155,330,365,631,673,816+extra]:seam(j)
	shoulders(157,1)
	shoulders(329,-1)
	shoulders(629,-1)
	shoulders(675,1)
	shoulders(814+extra,-1)
	shoulders(890+extra,-1)
	for j in 4:
		h.brush.draw_texture_rect(miters[j],Rect2(0 if j%2==0 else 219,0 if j<2 else bottom-10,10,10),false,rim_tint)
func map_lip():
	for x in [13,218]:
		bevel(x,12,x==13,true)
		bevel(x,150,x==13,false)
func ribbon():
	h.slab(Rect2(10,634,211,37),GLINT*rim_tint)
	h.slab(Rect2(11,635,209,35),Color("a0550c"))
	h.slab(Rect2(12,636,207,33),Color("2c0f22"))
	plane("ribbon",Rect2(14,639,203,28))
	for side in [0,1]:
		var x=12 if side==0 else 210
		var sx=x if side==0 else 215
		for y in [635,665]:
			h.rect(x,y if y==635 else y+3,9,2,Color("fac43a")*rim_tint)
			h.rect(sx,y,4,5,Color("ffc831")*rim_tint)
			h.rect(sx,y+1 if y==635 else y+3,4,1,GLINT*rim_tint)

func smoothed(im):
	im.fix_alpha_edges()
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func corner(left,upper):
	# A brushed gold miter. Blend the actual colors of the two rails over
	# a broad transition. No black keyline can cross the outside edge.
	var im=Image.create_empty(30,30,false,Image.FORMAT_RGBA8)
	for y in 30:
		var v=(y+.5)/3. if upper else (29.5-y)/3.
		var end=edge_strip[int(v)] if upper else bottom_strip[9-int(v)]
		for x in 30:
			var u=(x+.5)/3. if left else (29.5-x)/3.
			var stem=rail_strip.get_pixel(int(u) if left else 228-int(u),0)
			var mix0=smoothstep(-2.6,2.6,u-v)
			var c=stem.lerp(end,mix0)
			var ridge=1.-smoothstep(.0,1.62,absf(u-v))
			var amount=smoothstep(.7,3.8,u+v)*(1.-smoothstep(15.,19.,u+v))
			c=c.lerp(GLINT,ridge*amount*.32)
			im.set_pixel(x,y,c)
	return smoothed(im)
func gate_faces():
	# Three ownerships, with and without a little center mark for the map.
	# Each occupies a separate padded 84-pixel square in one small texture.
	var im=Image.create_empty(252,168,false,Image.FORMAT_RGBA8)
	var tones=[Color("e84425"),Color("ffcb45"),Color("2185cc")]
	for y in 84:
		var v=(y+.5)/3.-14.
		for x in 84:
			var u=(x+.5)/3.-14.
			var r=(absf(u)+absf(v))*.707107
			var edge=1.-smoothstep(7.5,8.35,r)
			if edge<=.0:continue
			for i in 3:
				var p=tones[i].lightened(.44*(1.-smoothstep(-7.,6.,v)))
				var rim=GLINT if v<.0 else tones[i].darkened(.35)
				p=p.lerp(rim,.85*smoothstep(4.05,5.75,r))
				var fill=RIM.lerp(p,1.-smoothstep(5.62,6.42,r))
				var dot=fill.lerp(RIM,1.-smoothstep(1.9,2.95,r))
				im.set_pixel(84*i+x,y,Color(fill,edge))
				im.set_pixel(84*i+x,84+y,Color(dot,edge))
	return smoothed(im)
func gate_pip(pos,owner,chart=false):
	var half=11.5 if chart else 14.
	var slot=1+int(signf(owner))
	var cut=Rect2(slot*84,84 if chart else 0,84,84)
	h.brush.draw_texture_rect_region(gate_atlas,Rect2(pos-Vector2.ONE*half,Vector2.ONE*half*2.),cut,Color.WHITE if chart else paint_tint)

func stud_face():
	var im=Image.create_empty(141,150,false,Image.FORMAT_RGBA8)
	var amber=Color("ffc535")
	var rim=Color("642704")
	var base=Color("ef8c03")
	var high=Color("fff3a7")
	var dark=Color("b65506")
	for y in 150:
		var v=(y+.5)/3.-23.5
		var c=amber.lerp(base,smoothstep(-15.,23.,v)*.82)
		for x in 141:
			var u=(x+.5)/3.-23.5
			var q=Vector2(absf(u),absf(v))-Vector2.ONE*16.
			var d=Vector2(maxf(q.x,.0),maxf(q.y,.0)).length()+minf(maxf(q.x,q.y),0.)-5.3
			var light=clampf(.42-v/26.-u/48.,.0,1.)
			var depth=smoothstep(-3.,-2.25,d)
			var face=c.lerp(dark.lerp(high,light),depth)
			face=face.lerp(rim,smoothstep(-1.85,-1.23,d))
			var drop=clampf(v/9.,0.,1.)*.56*(1.-smoothstep(.0,4.8,d))
			face.a=maxf(drop,1.-smoothstep(-.4,.4,d))
			im.set_pixel(x,y,face)
	return smoothed(im)

func stud(r,active,down=0.,hot=0.):
	var box=Rect2(r.position+Vector2(0,2.*down-hot),r.size)
	h.brush.draw_texture_rect(button_plate,Rect2(box.position-Vector2(2,2),Vector2(47,50)),false,Color.WHITE.lerp(Color("e5ad61"),down)*seal_tint)
	if hot>0. or active:h.slab(box.grow(-2),Color(GLINT*rim_tint,maxf(.31*hot,.23 if active else .0)))
	return box.get_center()
