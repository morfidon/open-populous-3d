extends RefCounted

# A dry approach with gentler footing may be a little longer. Keep
# every walkable cell available and the original octile heuristic.
# Sample one adjacent cell on each side so a local change never
# leaves stale grades just outside the changed rectangle.
const COST=Vector3(1.25,2.5,4.)
var w

func _init(world):
	w=world
	w.changed_land.connect(paint)
	paint(w.nav.region)

func paint(area:Rect2i):
	var box:Rect2i=area.grow(1).intersection(w.nav.region)
	if !box.has_area():return
	var nav:AStarGrid2D=w.nav
	nav.fill_weight_scale_region(box,1.)
	var source=box.grow(1)
	source.position+=Vector2i(w.W/2,w.H/2)
	var pixels:PackedFloat32Array=w.heights.get_region(source).get_data().to_float32_array()
	var pitch:int=source.size.x
	var north:int=box.position.y
	var west:int=box.position.x
	var radius:float=w.R
	for y in range(north,box.end.y):
		var row:int=(1+y-north)*pitch+1-west
		var widen:float=1./maxf(.04,cos(.5*y/radius))
		for x in range(west,box.end.x):
			var k:int=row+x
			var h:float=pixels[k]
			if h<.13:continue
			# Adjacent dry ground contributes to the cost whether occupied
			# or free, so freeing a building never leaves stale weights.
			var a:float=pixels[k-1]
			var b:float=pixels[k+1]
			var c:float=pixels[k-pitch]
			var d:float=pixels[k+pitch]
			if a<.13:a=h
			if b<.13:b=h
			if c<.13:c=h
			if d<.13:d=h
			var dx:float=(b-a)*widen
			var dy:float=d-c
			# A crest may hide two large steps on opposite sides.
			var edge:float=maxf(maxf(absf(a-h),absf(b-h))*widen,maxf(absf(c-h),absf(d-h)))
			var scale:float=1.+h/radius
			var slope2:float=maxf(dx*dx+dy*dy,2.72*edge*edge)/(scale*scale)
			if slope2<.49:continue
			var tier:int=1 if slope2<.93 else (2 if slope2<1.89 else 3)
			nav.set_point_weight_scale(Vector2i(x,y),COST[tier-1])
	neutral()

# In-flight changes use ordinary cost until the last overlapping edit
# settles. This also handles a save made before the first reshape tick.
func neutral():
	# Both a grade repaint and an in-flight reshape can change which
	# A* route wins even when no cell changed its walkable flag.
	w.invalidate_paths()
	for edit in w.edits:
		var box=Rect2i(edit[2]-Vector2i(14,14),Vector2i(29,29)).intersection(w.nav.region)
		if box.has_area():w.nav.fill_weight_scale_region(box,1.)
