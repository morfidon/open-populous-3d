extends Control

# A continuous full-bleed version of the game's own flyby. The actual
# screenshot and the title type have separate sampling and aspect rules.
const NAMEPLATE=preload("res://lettering.png")
const COAST=preload("res://landfall.png")
var typeface:SystemFont
var sail_face:SystemFont
const LEGEND=preload("res://sail_legend.png")
var target=.0
var fill=.0
var releasing=false
var opacity=1.
var letters=1.
var stage="Starting"
var age=.0
# The chapter page. It counts real time, because a load draws few frames.
var veil=.0
var failed=false
var probe=""
var steps=[]
var at_start=true
var sampled=.0
var audit=false
const Looks=preload("res://looks.gd")
# Set before a chapter sails: [over line, name, sentence].
var chapter=[]
var hand:SystemFont

# Mirror the loading picture's smooth gradients once. The sun and actual
# scene stay clear in the centre and the mark is drawn above both tints.
var sea_shade:GradientTexture2D
var sky_shade:GradientTexture2D

func falloff(sea:bool)->GradientTexture2D:
	var texture=GradientTexture2D.new()
	texture.width=2 if sea else 512
	texture.height=512 if sea else 256
	texture.fill=GradientTexture2D.FILL_LINEAR if sea else GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2.ZERO if sea else Vector2(.5,.5)
	texture.fill_to=Vector2(0.,1.) if sea else Vector2(1.,.5)
	var ramp=Gradient.new()
	var colour=Color("020d20") if sea else Color("061536")
	ramp.set_color(0,Color(colour,.0 if sea else .34))
	ramp.set_color(1,Color(colour,.78 if sea else .0))
	for i in range(0 if sea else 1,24):
		var v=i/24.
		var u=v*(1.+.14*(1.-v)) if sea else 1.-v
		var strength=u*u*(3.-2.*u)
		ramp.add_point(.62+.38*v if sea else v,Color(colour,strength*(.78 if sea else .34)))
	texture.gradient=ramp
	return texture

func _ready():
	sea_shade=falloff(true)
	sky_shade=falloff(false)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	typeface=SystemFont.new()
	typeface.font_names=PackedStringArray(["Georgia","Cambria","Times New Roman","Noto Serif","DejaVu Serif","Liberation Serif"])
	typeface.font_weight=700
	typeface.hinting=TextServer.HINTING_LIGHT
	sail_face=SystemFont.new()
	sail_face.font_names=PackedStringArray(["Palatino Linotype","Cambria","Times New Roman","Noto Serif","DejaVu Serif","Liberation Serif"])
	sail_face.font_weight=700
	sail_face.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	sail_face.hinting=TextServer.HINTING_LIGHT
	hand=SystemFont.new()
	hand.font_names=PackedStringArray(["Constantia","Cambria","Georgia","Noto Serif","DejaVu Serif","Liberation Serif"])
	hand.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	hand.hinting=TextServer.HINTING_LIGHT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func show_stage(rate,caption=""):
	if rate<.0:
		if !visible:return
		releasing=true
		return
	if !visible or releasing:
		visible=true
		releasing=false
		age=.0
		veil=.0
		opacity=1.
		letters=1.
		modulate.a=opacity
		fill=.0
		target=.0
	target=maxf(target,minf(1.,rate))
	# The initial cover sets its own native handoff. Subsequent
	# in-game journeys begin at the water's edge.
	if !caption.is_empty():stage=caption
	queue_redraw()

func _process(dt):
	if !visible:return
	age+=minf(dt,.04)
	if age>.05:veil=minf(1.,veil+minf(dt,.12)*2.)
	# Reach the actual final checkpoint on screen before the fade. A slow
	# compile may stall a frame, but cannot teleport the vessel across it.
	var before=fill
	fill=move_toward(fill,target,minf(dt,.045)*maxf(.22 if !releasing else 2.85,6.*(target-fill)))
	if releasing and before==target:
		opacity=maxf(.0,opacity-minf(dt,.05)*2.83)
		# Retire the splash lettering before the menu lettering arrives.
		letters=smoothstep(.63,1.,opacity)
		modulate.a=smoothstep(.0,.63,opacity)
		if opacity<=.0:
			hide()
			chapter=[]
			return
	if before!=fill or !releasing or opacity>.4:queue_redraw()

# Fixed units are shared with the native cover. Only the landscape is cropped.
const VIEW=Vector2(1672.,941.)
const PIECES=[
	# The stem, pole and the furled strip at the masthead
	[3.4,0x171d25,0.9,1,6,0,-41],
	[2,0xd88317,1,1,6,0,-41],
	[0.82,0xffdf73,1,0.3,5,-0.4,-41],
	[0,0xffd04e,1,-0.8,-42.8,4.2,-44.3,1.9,-41,3.8,-39.8,-0.4,-39],
	# Sunlit cloth. The rounded leech bends independently of the hull.
	[0,0x35241a,1,-21,3,-15,-5,-11,-13,-8,-22,-7,-31,-8,-37,-12,-43,-5,-41,3,-37,10,-31,17,-22,21,-14,24,-3,25,0.1,17,-0.8,6,-0.8,-5,0.9],
	[0,0xcd7414,1,-19,1,-14,-6,-10,-15,-7,-24,-6.8,-31,-8.5,-39,-10,-41.7,-3,-39.6,4,-35.2,12,-27.5,17,-20,21,-11,23,-1.7,14,-2.5,4,-1.9,-7,-0.3],
	[0,0xf7a922,1,-17.5,-0.1,-13,-7,-9,-16,-6.4,-25,-6,-32,-9,-40.3,-1,-38,7,-32.2,13,-25.5,19,-15,22.5,-2.6,11,-3.3,-2,-2.1],
	[0,0xffca3c,1,-15,-2,-9.6,-14,-6.1,-24.4,-6.1,-32.5,-9,-40.7,-3,-39,4,-34.8,11,-28,16,-20,19.5,-11,20.5,-4.2,11,-4.6,-2,-3.5],
	[0,0xffe178,0.83,-8.4,-40.7,-1.9,-38,4,-34,11,-27.8,17,-18.9,20.3,-10.7,22.3,-3.1,18.5,-7.2,13.2,-19.5,8.5,-27,1.6,-34.5],
	[0,0xffe887,0.62,-10.3,-6.1,-8.2,-14,-5.7,-24,-6.4,-36.2,-3,-30,-3,-23,-5,-13.7],
	[0,0xffb226,0.95,-3.4,-36,1.1,-31.6,5.6,-24.4,8,-17.2,9,-10,8.8,-4.2,7,-14,3,-26],
	[1.13,0xfff0a0,1,-10.3,-41.6,-2.8,-38.9,4.6,-34,11.3,-27.5,16.3,-20.3,20.4,-11.2,22.9,-2.5],
	[0.93,0xffdf5b,1,-17.7,0.3,-9.6,-1.9,2.4,-3.2,12.7,-3.9,21.5,-3],
	[0.74,0xa65a14,0.7,-9.5,-40.1,-6,-30,-6.7,-21.2,-9.6,-11.8,-15.4,-1.8],
	[0.7,0xcc7c1d,0.52,-10.8,-12.1,-0.2,-15.1,8.9,-15.7,18.8,-14.5],
	[0.65,0xffec9e,0.6,-10.5,-12.9,-0.2,-15.9,8.7,-16.5,18.2,-15.6],
	# Carved hull, high prow and reflected gunwale
	[0,0x152231,1,-34,-2.8,-24,1.3,-11,3.2,3,3.7,14.4,2.5,24,0.5,34,-4,30.5,2.4,25.3,8.1,20.4,12.4,-23.6,12.4,-29,6.1],
	[0,0xa04c11,1,-32,-0.7,-22,3.4,-10,4.3,3,4.8,17.4,3.7,26,1,32,-1.9,27.7,4.7,21.5,11.6,-23,11.1],
	[0,0xe98916,1,-30.7,0.1,-21,3.8,-10,5.1,7.5,5,21.6,2.9,31.7,-1.4,26.1,5.2,17.5,9.3,-22,9.8],
	[0,0xffc12c,1,-25,2.9,-13,5.6,0.6,6.3,14,5.5,27.7,1.6,21,6.5,6.7,8.9,-17.5,9.1],
	[1.48,0xffe79d,1,-32,-1.3,-23.5,2,-13,3.8,0.7,4.6,14.8,3.6,24,1.5,32.4,-2.1],
	[0.9,0xffce40,1,-22.3,10.6,1,11,20.5,10.3,25,7],
	[0.8,0x94400c,0.91,-22.6,6.3,-12,7.4,6.4,7.5,15,6.6,23,4.4],
	[1.1,0xfff1ab,1,5,4.55,14.5,3.8,21.3,2.5],
	[0.9,0xffd866,1,26.3,4.9,32.3,-2.2],
	[1.3,0xfff3bc,1,-22.8,11.9,-9.9,12.3,10.1,12.1,19.1,11.8],
]

func ink(rgb:int,strength:float):
	return Color(Color.hex((rgb<<8)|255),strength*letters)

func ray(rgb:int,strength:float,width:float,x:float,y:float,end:float,rise=.0):
	if strength<=.0:return
	draw_line(Vector2(x,y),Vector2(end,y+rise),ink(rgb,strength),width,true)

func coil(x,y,r,diamond,mirror):
	var dx=-r if mirror else r
	var pts=PackedVector2Array([
		Vector2(dx*.97,r),Vector2(-dx,r),Vector2(-dx,-r),Vector2(dx,-r),
		Vector2(dx,.49*r),Vector2(-.48*dx,.49*r),Vector2(-.48*dx,-.46*r),
		Vector2(.46*dx,-.46*r),Vector2(.46*dx,.0),Vector2.ZERO])
	for j in pts.size():
		if diamond:pts[j]=pts[j].rotated(PI*.25)
		pts[j]+=Vector2(x,y)
	draw_polyline(pts,ink(0x071626,.90),r*.61,true)
	draw_polyline(pts,ink(0xb46014,1.),r*.37,true)
	draw_polyline(pts,ink(0xffcf38,1.),r*.26,true)
	draw_line(pts[2],pts[3],ink(0xffef91,.97),.11*r,true)

func words(face,caption,left,baseline,width,px,k,colour):
	# Text remains in pixel coordinates so small letters stay crisp even
	# with the expanded viewport on a wide display.
	var em=maxi(8,roundi(px*k))
	var span=maxf(.1,face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,em).x)
	var at=Vector2(left*k,baseline*k)
	draw_set_transform(at,.0,Vector2(width*k/span,px*k/em))
	var dark=ink(0x041324,.88)
	var edge=ink(0x281620,.88)
	draw_string_outline(face,Vector2(.0,1.4*k),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,em,maxi(1,roundi(em*.062)),dark)
	draw_string_outline(face,Vector2.ZERO,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,em,maxi(1,roundi(em*.03)),edge)
	draw_string(face,Vector2.ZERO,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,em,ink(colour,1.))
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*k)

func vessel(x,y,k,phase):
	draw_set_transform(Vector2(x,y)*k,.0,Vector2.ONE*k)
	# Each row of the sail's reflection slips sideways at a different rate.
	ray(0x33e8ff,.05,15.4,-31.,12.4,30.)
	ray(0x38f1ff,.07,11.4,-31.,12.4,30.)
	ray(0x38f1ff,.10,7.6,-31.,12.4,30.)
	ray(0xff9812,.11,11.3,-24.,14.2,23.)
	ray(0xffb019,.16,7.7,-24.,14.2,23.)
	for i in 17:
		var v=i/16.
		var z=13.+v*34.+sin(phase*5.-i*1.42)*.76
		var extent=(1.-v)*(30. if i<3 else 18.)+2.5
		var half=extent*(.78+.23*sin(phase*4.-i*2.7))
		var drift=sin(phase*3.-i*.78)*(2.6+v*4.)-3.*v
		var level=(1.-v*v)*(.81+.18*sin(phase*5.-i*1.23))
		ray(0xff8e15,level*.051,12.4,drift-half,z+.5,drift+half)
		ray(0xff9814,level*.11,7.9,drift-half,z+.5,drift+half)
		ray(0xff9b19,level*.29,4.4,drift-half,z+.5,drift+half)
		ray(0xffc235,level,1.71,drift-half,z,drift+half,sin(i+phase*4.)*.79)
		ray(0xfff5aa,level,1.18,drift-half*.59,z-.42,drift+half*.39)
		var side=-1. if i%2==0 else 1.
		ray(0xffd675,level*.88,1.07,drift+side*(half+5.),z,drift+side*(half+10.+3.*sin(i+phase*6.)))
	var bob=.82*sin(phase*4.)+.43*sin(phase*7.)
	var tilt=deg_to_rad(1.43*sin(phase*3.+.4)+.48*sin(phase*6.))
	draw_set_transform(Vector2(x,y+bob)*k,tilt,Vector2.ONE*k)
	var billow=1.35*sin(phase*4.)+.56*sin(phase*7.+.9)
	for part in PIECES:
		var pts=PackedVector2Array()
		for j in range(3,part.size(),2):
			var t=maxf(.0,(-float(part[j+1])-4.)/40.)
			pts.append(Vector2(part[j]+billow*t*t,part[j+1]))
		var tone=ink(part[1],part[2])
		if part[0]>.0:draw_polyline(pts,tone,part[0],true)
		else:draw_colored_polygon(pts,tone)
	ray(0xffdc5d,.88,1.94,-36.,12.,33.)
	ray(0xffffef,.98,1.28,-21.,12.,6.)
	for i in 8:
		var side=-1. if i%2==0 else 1.
		var tip=side*(27.+i*1.64+sin(i+phase*4.)*2.1)
		ray(0xffe491,.88,1.05,tip,11.+sin(phase*7.+i*2.2)*1.45,tip+side*(1.9+i%3))
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*k)

# Baselines and optical spacing match the loading picture. Keep the letterforms
# at their natural proportions, including the loop below the g.
const SAIL_X=[0.,23.,42.8,56.8,70.5,84.1,108.,129.4,139.5,157.1,176.8,190.2]

func engrave(text:String,x:float,y:float,em:int,step:float,colour:int):
	for i in text.length():
		var glyph=text[i]
		if glyph==" ":continue
		var pen=Vector2(x+(step*i if step>.0 else SAIL_X[i]),y)
		draw_char_outline(sail_face,pen+Vector2(.0,1.5),glyph,em,1,ink(0x041526,.78))
		draw_char_outline(sail_face,pen,glyph,em,1,ink(0x07192b,.49))
		draw_char(sail_face,pen+Vector2(.0,.84),glyph,em,ink(0xb6782c,.93))
		draw_char(sail_face,pen,glyph,em,ink(colour,1.))

func filigree(mid:float,y:float,side:float):
	var x=mid+side*167.
	var points=PackedVector2Array([Vector2(x-5.,y),Vector2(x,y-3.45),Vector2(x+5.,y),
		Vector2(x,y+3.45),Vector2(x-5.,y)])
	draw_polyline(points,ink(0x331d17,.66),2.7,true)
	draw_polyline(points,ink(0xffcb60,.96),1.52,true)
	draw_polyline(points.slice(0,3),ink(0xfff0b0,.85),.77,true)
	ray(0xf4a737,.91,1.65,x+side*9.,y,x+side*34.)
	ray(0xffec94,.85,.79,x+side*9.,y-.43,x+side*35.)
	ray(0xffcb6b,.71,1.12,x+side*34.,y,x+side*53.)
	ray(0xffce73,.45,.82,x+side*53.,y,x+side*68.)

func rail(w,y,k,phase):
	var n=100 if fill>=1. else mini(99,roundi(fill*100.))
	var digits=str(n)
	var mid=w*.5
	var line=y-69.5
	filigree(mid,line-11.65,-1.)
	filigree(mid,line-11.65,1.)
	engrave("Setting sail",mid-149.,line,38,.0,0xfff3d9)
	# Tabular figures grow leftward. The percent sign never moves.
	engrave(digits,mid+102.5-18.5*(digits.length()-1),line,35,18.5,0xffdc86)
	engrave("%",mid+122.,line-2.2,26,18.5,0xffdc86)
	var edge=w*.086
	var lo=edge+11.
	var hi=w-lo
	var tip=lerpf(lo,hi,fill)
	# Compress the last few pixels of the hull's travel without touching
	# the two gold spirals. The light edge follows the measured fill exactly.
	var boat=tip+36.*(exp((lo-tip)/44.)-exp((tip-hi)/44.))
	ray(0x0b1626,.80,5.1,lo-1.,y+.36,hi+1.)
	ray(0x8c3410,1.,3.3,lo-1.,y+.28,hi+1.)
	ray(0xffb415,1.,2.1,lo-1.,y+.05,hi+1.)
	ray(0xffdf62,1.,.95,lo-1.,y-.49,hi+1.)
	if tip-lo>.05:
		var count=ceili((tip-lo)/3.2)
		var light=PackedVector2Array()
		var foam=PackedVector2Array()
		for i in count+1:
			var x=minf(tip,lo+i*3.2)
			if i>0 and x-light[-1].x<.03:continue
			var u=x-lo
			var z=sin(.095*u+phase*6.)*.64+sin(.307*u-phase*9.)*.56+sin(.61*u+phase*4.)*.43
			light.append(Vector2(x,y+z))
			foam.append(Vector2(x,y-.55*z+sin(.39*u-phase*8.)*1.42))
		# The same half-unit glow falloff as the native rail.
		var energy=.62
		for i in range(1,37):
			var after=.62*exp(-.00425*i*i)
			ray(0x04d9f6,(energy-after)/(1.-after),i,lo,y,tip)
			energy=after
		draw_polyline(light,ink(0x0fffff,.23),6.6,true)
		draw_polyline(light,ink(0x0fffff,.44),5.25,true)
		draw_polyline(light,ink(0x06f5ff,.98),4.2,true)
		ray(0x91ffff,1.,2.38,lo,y,tip)
		draw_polyline(foam,ink(0x78ffff,1.),1.57,true)
		draw_polyline(light,ink(0xf7ffff,.98),1.55,true)
		var t=8.
		while t<tip-lo-8.:
			var p=.5+.5*sin(t*.19+phase*7.)
			var x=lo+t+2.*sin(t-phase*5.)
			var z=sin(t*.5+phase*7.)*(1.43+1.57*p)
			ray(0xdeffff,p,1.28,x-3.*p,y+z,x+5.*p,sin(t*2.+phase*6.))
			t+=16.3
	coil(edge,y-.65,8.35,false,false)
	coil(w-edge,y-.65,8.35,false,true)
	vessel(boat,y,k,phase)

# The name of the chapter and why we sail, above the boat. Long loads are
# the one quiet minute a player has to read it.
func voyage(w,h):
	var show=smoothstep(.0,1.,veil)
	if show<=.0:return
	var mid=w*.5
	var lines=[]
	var line=""
	for word in chapter[2].split(" ",false):
		var next=word if line=="" else line+" "+word
		if line!="" and hand.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x>760.:
			lines.append(line)
			line=word
		else:line=next
	lines.append(line)
	var y=h-203.-(lines.size()-1)*33.
	var rows=[[typeface,chapter[0],19,y-104.,0xf1c676],[typeface,chapter[1],50,y-49.,0xfff3d9]]
	for i in lines.size():rows.append([hand,lines[i],25,y+i*33.,0xf4e8cc])
	for row in rows:
		var span=row[0].get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,row[2]).x
		var p=Vector2(mid-span*.5,row[3]+(1.-show)*6.)
		draw_string_outline(row[0],p+Vector2(0,1.5),row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,row[2],5,ink(0x041324,.42*show))
		draw_string(row[0],p+Vector2(0,1.6),row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,row[2],ink(0x041324,.85*show))
		draw_string(row[0],p,row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,row[2],ink(row[4],show))

func _draw():
	if size.x<1. or size.y<1.:return
	draw_set_transform(Vector2.ZERO)
	var extent=COAST.get_size()
	# The camera shot includes an extra third on both axes. Widen
	# the view on ultrawide and reveal sky and water on tall screens.
	var ratio=size/extent
	var dst=extent*maxf(maxf(ratio.x,ratio.y),minf(ratio.x,ratio.y)*4./3.)
	draw_texture_rect(COAST,Rect2((size-dst)*.5,dst),false)
	if letters<=.0:return
	var k=minf(size.x/VIEW.x,size.y/VIEW.y)
	var w=size.x/k
	var h=size.y/k
	var x=57.*w/VIEW.x
	var top=32.*h/VIEW.y
	var cx=x+267.5
	var tint=Color(Color.WHITE,letters)
	draw_texture_rect(sea_shade,Rect2(Vector2.ZERO,size),false,tint)
	draw_texture_rect(sky_shade,Rect2(Vector2(cx-584.,top-240.)*k,Vector2(1168.,646.)*k),false,tint)
	var mark=NAMEPLATE.get_size()
	mark*=minf(535./mark.x,149./mark.y)
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*k)
	draw_texture_rect(NAMEPLATE,Rect2(Vector2(cx,top+74.5)-mark*.5,mark),false,Color(Color.WHITE,letters))
	draw_texture_rect(LEGEND,Rect2(cx-222.,top+148.5,444.,38.),false,tint)
	if failed:
		var width=minf(w*.84,maxf(450.,typeface.get_string_size(stage,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x))
		words(typeface,stage,(w-width)*.5,h-81.,width,25.,k,0xfff3d9)
	else:
		# Wall time only synchronizes the wave with the loading picture's last
		# frame. Model, scene and world completion alone move the boat.
		if !chapter.is_empty() and Looks.on("ui_loading"):voyage(w,h)
		rail(w,h-65.,k,fposmod(Time.get_unix_time_from_system(),12.)*TAU/12.)
	draw_set_transform(Vector2.ZERO)
