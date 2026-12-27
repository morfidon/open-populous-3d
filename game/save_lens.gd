extends RefCounted

# A foreground boat, gangway, passengers and ropes are painted as one.
# Recomputing the view only gives the new target, not its current blend,
# or the short hold when the camera has just cleared the obstruction.
const Fields=preload("res://save_omens.gd")
# Four camps with three balloons, four outer ships and two lagoon boats.
const CONVOY_COUNT=4*(3+4+2)

static func read(lens):
	return [lens.ease,lens.hold,lens.intro,lens.amount,lens.shown,lens.alarm,lens.sight!=null,lens.first_sample]

static func opacity(g,mesh):
	if g.sight and g.sight.has_method("opacity"):return g.sight.opacity(mesh)
	return mesh.transparency

static func separate_tool(u):
	# A carried bow stays attached to the rider. Only independently
	# stowed gear uses the costume tween instead of the hull fade.
	return u.get("grip") is MeshInstance3D and u.grip.get("carried")==null

static func capture(g):
	var sky=g.climate
	var data={"scout":read(sky.scout_mask),"scenery":{},"fleet":{},"crew":{},"bows":{}}
	# A carried bow travels between hand and back during embarkation,
	# landing and ladder traversal. This layer is independent of the clip.
	for u in g.units:
		if u.ragdoll or u.role!="slinger" or !is_instance_valid(u.get("grip")):continue
		if u.grip.carried or u.grip.stow>.0 or u.ship or u.debark>.0 or u.garrison:
			data.bows[u.id]=[u.grip.stow,u.grip.carried]
	for index in sky.boats.size():
		var boat=sky.boats[index]
		if !boat.get("lost",false):data.scenery[index]=read(boat.lens)
	# The distant basin is shared by both missions. Its craft can be
	# visible before the player issues any order to its army.
	var escorts=g.basin.get("escorts")
	if escorts is Array and escorts.any(func(view):return !view.first_sample):
		data.convoys=[]
		for view in escorts:data.convoys.append(read(view))
	if !g.fleet:return data
	for c in g.fleet.items:
		data.fleet[c.id]=read(g.fleet.art.frames[c.id].lens)
	for u in g.units:
		if u.ragdoll or (!u.ship and u.debark<=.0):continue
		var tool_alpha=u.grip.transparency if separate_tool(u) else -1.
		# Attached actors are painted by their vehicle. A freed actor
		# finishes its own transition once it has stepped off the rail.
		var alpha=.0 if u.ship else opacity(g,u.body)
		if alpha>.0 or tool_alpha>=.0:data.crew[u.id]=[alpha,tool_alpha,maxf(alpha,u.body.get_meta("exit_shade",alpha)),u.body.get_meta("exit_depth",u.body.has_meta("sight_switch"))]
	return data

static func fraction(value,initial=false):
	return Fields.real_number(value) and ((value>=.0 and value<=1.) or (initial and value==-1.))

static func valid_row(row):
	if !(row is Array) or row.size() not in [6,8] or typeof(row[5])!=TYPE_BOOL:return false
	if row.size()==8 and (typeof(row[6])!=TYPE_BOOL or typeof(row[7])!=TYPE_BOOL):return false
	for i in 5:
		if !fraction(row[i],i==4):return false
	return true

static func valid(data,ids,craft):
	if !(data is Dictionary) or !valid_row(data.get("scout")):return false
	for key in ["fleet","crew","scenery"]:
		if !(data.get(key) is Dictionary):return false
	if data.has("convoys"):
		if !(data.convoys is Array) or data.convoys.size()!=CONVOY_COUNT:return false
		for row in data.convoys:
			if !valid_row(row):return false
	if !(data.get("bows",{}) is Dictionary):return false
	for id in data.get("bows",{}):
		if typeof(id)!=TYPE_INT or !ids.has(id) or ids[id].role!="slinger":return false
		var bow=data.bows[id]
		if !(bow is Array) or bow.size()!=2 or !fraction(bow[0]) or typeof(bow[1])!=TYPE_BOOL:return false
	if data.fleet.size()!=craft.size():return false
	for c in craft:
		if !valid_row(data.fleet.get(c.id)):return false
	for index in data.scenery:
		if !Fields.integer(index,0,31) or !valid_row(data.scenery[index]):return false
	for id in data.crew:
		if typeof(id)!=TYPE_INT or !ids.has(id):return false
		var pair=data.crew[id]
		if !(pair is Array) or pair.size() not in [2,3,4] or !fraction(pair[0]) or !fraction(pair[1],true):return false
		if pair.size()==4 and typeof(pair[3])!=TYPE_BOOL:return false
		if pair.size()>=3 and (!fraction(pair[2]) or pair[2]<pair[0]):return false
		if !ids[id].ship and (!Fields.real_number(ids[id].get("debark")) or ids[id].debark<=.0):return false
	return true

static func apply(g,lens,row):
	if row.size()==8:
		# A fresh scene samples a new lens before loading. Drop its
		# temporary mask before reapplying the original depth mode.
		if lens.sight and !row[6]:
			for mesh in lens.components:lens.sight.release_coat(mesh)
			for list in lens.members.values():
				for mesh in list:lens.sight.release_coat(mesh)
		lens.sight=g.sight if row[6] else null
		lens.first_sample=row[7]
	lens.ease=row[0]
	lens.hold=row[1]
	lens.intro=row[2]
	lens.amount=row[3]
	lens.alarm=row[5]
	lens.shown=-1.
	if "sun" in lens:lens.sun=g.sight
	lens.paint(maxf(.0,row[4]))
	lens.shown=row[4]

# Easing is driven by the presentation clock, independent of fixed ticks
# or game speed. Invert the live sine curve at the saved opacity, then
# run only the unconsumed portion. Never restart an easing ramp on load.
static func phase(fraction_left):
	return acos(clampf(fraction_left*2.-1.,-1.,1.))/PI

static func remaining(t):
	return .5+.5*cos(t*PI)

static func gear(t,mesh,target):
	if is_instance_valid(mesh):mesh.transparency=lerpf(target,1.-target,remaining(t))

static func release(t,initial,meshes,actor,sight):
	if actor.ragdoll or actor.ship:return
	var value=initial*remaining(t)
	if is_instance_valid(actor.body):
		actor.body.set_instance_shader_parameter("fall_visibility",1.-value)
	for mesh in meshes:
		if !is_instance_valid(mesh):continue
		if sight and sight.has_method("opacity"):sight.cut(mesh,value)
		else:mesh.transparency=value

static func restore(g,data):
	var sky=g.climate
	apply(g,sky.scout_mask,data.scout)
	sky.scout_fade=sky.scout_mask.amount
	for index in data.scenery:
		if index<sky.boats.size() and !sky.boats[index].get("lost",false):
			apply(g,sky.boats[index].lens,data.scenery[index])
	for id in data.get("bows",{}):
		var actor=g.by_id(id)
		if actor==null or actor.ragdoll or !is_instance_valid(actor.get("grip")):continue
		var grip=actor.grip
		grip.stow=data.bows[id][0]
		grip.carried=data.bows[id][1]
		grip.frame_id=Engine.get_process_frames()
		grip.sync()
	# Basin.render reconstructs each guard and hull from the saved
	# clock. Restore only the current obstruction blend and its hold.
	if data.has("convoys"):
		var escorts=g.basin.get("escorts")
		if escorts is Array and escorts.size()==data.convoys.size():
			for i in escorts.size():
				var view=escorts[i]
				apply(g,view,data.convoys[i])
				# A partially veiled hull can be outside the usual crew
				# animation range when the camera moves during a fade.
				if view.shown>.0:g.basin.sample_deck(i,g.elapsed)
	if !g.fleet:return
	for c in g.fleet.items:
		apply(g,g.fleet.art.frames[c.id].lens,data.fleet[c.id])
	for id in data.crew:
		var u=g.by_id(id)
		if u==null or u.ragdoll:continue
		var pair=data.crew[id]
		if pair[0]>.0 and !u.ship:
			var members=u.node.find_children("*","GeometryInstance3D",true,false)
			if separate_tool(u):members.erase(u.grip)
			var initial=pair[2] if pair.size()>=3 else pair[0]
			var depth=pair[3] if pair.size()>=4 else true
			var painter=g.sight if depth else null
			u.body.set_meta("exit_depth",depth)
			u.body.set_meta("exit_shade",initial)
			var offset=phase(pair[0]/initial)
			release(offset,initial,members,u,painter)
			var tw=u.node.create_tween()
			tw.tween_method(release.bind(initial,members,u,painter),offset,1.,.27*(1.-offset))
		if pair[1]>=.0 and separate_tool(u):
			u.grip.transparency=pair[1]
			var target=1. if u.ship else .0
			if !is_equal_approx(pair[1],target):
				var tw=u.node.create_tween()
				var offset=phase(absf(pair[1]-target))
				tw.tween_method(gear.bind(u.grip,target),offset,1.,.28*(1.-offset))
