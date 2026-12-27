extends RefCounted

# What each finished chapter leaves on the shelf: the object, how the
# narrator speaks of it and what the chapter changed on the islands.
# A KEEPSAKES list in voyage_lines.gd, with the same four fields, replaces
# these rows. Pictures: menu_art/keep_<object>.png, modelled and rendered by
# "bell" is modelled too but not used yet.
const ROWS=[
	["shoes","His shoes","Small enough to hold in one hand. I've packed them.","The western beacon burns again, and someone across the water has answered it."],
	["shell","A shell with two windows","He cut them so a little crab could look out.","A castaway family has a roof, and we know my brother came ashore alive."],
	["hem","The hem of a blue sail","Three white houses in a row. Everything round the stitches tore. They held.","The hill has a watch again, and the families on the beach can sleep."],
	["ashmap","The youngest one's map","Drawn in ashes after supper, with a boat at the edge.","Three families who fled apart share one fire, and we know which bay to look for."],
	["mast","A piece of the mast","The fire took most of his name. It left me the arrow.","The strait can be crossed, and the wreck is found. He lived through it."],
	["stone","The stone on Crown","Two lights together. The third was late.","Past the lookouts there is a valley full of lanterns, and he is in it."],
	["latch","The latch of the second door","Her own boy went out by one door. My brother came in by the other.","Families who slept on the water have a floor under them, and I know who raised him."],
	["sail","A strip of fishing sail","Three lanterns on every one. He taught them that.","The blockade is broken, and the neighbours' boats are home."],
	["knot","The knot he ties","Still slow. I'd know it anywhere.","I found him. He is home, and home is here."],
	["lantern","The third lantern","He had it tied. He was making me wait.","The village stands."]
]
static var pictures={}

static func row(index:int)->Array:
	var story=load("res://voyage_lines.gd").get_script_constant_map().get("KEEPSAKES",ROWS)
	return story[index] if index>=0 and index<story.size() else ROWS[clampi(index,0,ROWS.size()-1)]

static func picture(id:String)->Texture2D:
	if !pictures.has(id):
		var path="res://menu_art/keep_"+id+".png"
		var t=CanvasTexture.new()
		t.diffuse_texture=load(path if ResourceLoader.exists(path) else "res://menu_art/keep_lantern.png")
		t.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pictures[id]=t
	return pictures[id]
