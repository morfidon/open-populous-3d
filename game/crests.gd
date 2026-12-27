extends RefCounted
# The small sign over everybody who is warded, purified, rallied or hidden: a dark
# line of four pixels with a bright one of two on top. A polyline of its own needs up to
# five polygons with their own graphics buffers, twice per person. Here all signs of
# a frame are one list of triangles with the same shape and the same soft rim.
const WARD=0
const RALLY=1
const VEIL=2
const SHAPES=[[Vector2(-4,-2),Vector2(0,1.8),Vector2(4,-2)],[Vector2(-4,2),Vector2(0,-1.8),Vector2(4,2)],[Vector2(-4,0),Vector2(0,0),Vector2(4,0)]]
# Godot draws a smooth line of 4 or 2 pixels with this solid core and this rim.
# Measured: with them every pixel agrees within 2 of 255.
const CORES=[2.82,1.]
const RIM=1.25
static var stock=[]
static var weave
# The corners of every sign in the order of the triangles, kept for the next frame.
static var order=PackedInt32Array()
static var woven=0
static var inks={}
var points=PackedVector2Array()
var colors=PackedColorArray()

# Two lines of three points, each point four corners across, and one more row
# beyond either end: 40 corners. True where the rim ends.
const CORNERS=40
static func _cut(line:Array)->PackedVector2Array:
	var out=PackedVector2Array()
	for width in CORES:
		var rows=[]
		for i in 3:
			var into:Vector2=(line[maxi(i,1)]-line[maxi(i,1)-1]).normalized()
			var from:Vector2=(line[mini(i,1)+1]-line[mini(i,1)]).normalized()
			var side:=(into+from).normalized().orthogonal()
			side/=maxf(.1,side.dot(into.orthogonal()))
			var row=[]
			for reach in [width*.5+RIM,width*.5,-width*.5,-width*.5-RIM]:row.append(line[i]+side*reach)
			rows.append(row)
		var first:Vector2=(line[0]-line[1]).normalized()*RIM
		var last:Vector2=(line[2]-line[1]).normalized()*RIM
		rows.push_front(rows[0].map(func(p):return p+first))
		rows.append(rows[-1].map(func(p):return p+last))
		for row in rows:out.append_array(PackedVector2Array(row))
	return out

static func _soft(row:int,k:int)->bool:return k==0 or k==3 or row==0 or row==4

static func _weave()->PackedInt32Array:
	var out=PackedInt32Array()
	for base in [0,20]:
		for i in 4:
			for k in 3:
				var quad=[[i,k],[i,k+1],[i+1,k+1],[i+1,k]]
				# A corner of the rim is cut from its solid point outward.
				var turn=[0,1,2,0,2,3]
				if _soft(i,k+1)!=_soft(i+1,k):turn=[1,2,3,1,3,0]
				elif _soft(i,k)==_soft(i+1,k+1) and _soft(i,k) and !_soft(i,k+1):turn=[1,2,3,1,3,0]
				for j in turn:out.append(base+quad[j][0]*4+quad[j][1])
	return out

static func _ink(dark:Color,bright:Color)->PackedColorArray:
	var key=[dark,bright]
	if inks.has(key):return inks[key]
	var out=PackedColorArray()
	for c in [dark,bright]:
		for i in 20:out.append(Color(c.r,c.g,c.b,.0 if _soft(i>>2,i&3) else c.a))
	inks[key]=out
	return out

func _init():
	if !stock.is_empty():return
	weave=_weave()
	for line in SHAPES:stock.append(_cut(line))

func add(shape:int,top:Vector2,dark:Color,bright:Color):
	points.append_array(Transform2D(.0,top)*(stock[shape] as PackedVector2Array))
	colors.append_array(_ink(dark,bright))

func spill(item:RID):
	if points.is_empty():return
	var signs:=points.size()/CORNERS
	while woven<signs:
		for i in weave:order.append(i+woven*CORNERS)
		woven+=1
	RenderingServer.canvas_item_add_triangle_array(item,order.slice(0,signs*weave.size()),points,colors)
	points.clear()
	colors.clear()
