extends RefCounted

# Validate the selected world without creating gameplay objects. These
# functions run both at title and on the background save worker.
const Atlas=preload("res://atlas.gd")
const Worlds=preload("res://campaign_planets.gd")
const Missions=preload("res://missions.gd")
const Scout=preload("res://scout.gd")

static func capture(g,data):
	if g.stage_index<0:return
	data.stage_index=g.stage_index
	data.stage_revision=Atlas.revision(g.stage_index)
	data.mission=g.mission.snapshot().duplicate(true)

static func valid(data):
	if !data.has("stage_index"):
		if data.has("stage_revision") or data.has("mission"):return false
		return !data.has("scout") or Scout.valid_snapshot(data.scout)
	var chapter=data.stage_index
	if typeof(chapter)!=TYPE_INT or chapter<0 or chapter>=10:return false
	if !data.long or data.main.get("testing",true)!=false:return false
	if !data.has("mission") or typeof(data.get("stage_revision"))!=TYPE_INT:return false
	if data.seed!=Atlas.seed_for(chapter) or data.stage_revision!=Atlas.revision(chapter):return false
	if !Missions.valid_snapshot(data.mission,chapter):return false
	if !preload("res://voyage_save.gd").valid_fixtures(data.get("outposts")):return false
	var world=Worlds.profile(chapter)
	if !world.has("span") or world.get("seed")!=data.seed:return false
	var span=float(world.span)
	return data.has("scout") and Scout.valid_snapshot(data.scout,span,span*.25-7.)

# Desktop sandbox saves predate variable world sizes. Every fixed
# settlement record of a campaign sits inside its chapter's play area.
static func village(data):
	if !data.has("stage_index"):return true
	var span=float(Worlds.profile(data.stage_index).span)
	var town=data.village
	# The final return journey remains playable after the rival hearth falls.
	var core=town.get("red_health")
	if typeof(core) not in [TYPE_INT,TYPE_FLOAT] or !is_finite(float(core)) or core<0:return false
	for key in ["wood","beds","halls","wood_in","spent","hand_count","crew_marks","harms","finished","healed"]:
		var pair=town.get(key)
		if !(pair is Array) or pair.size()!=2:return false
		for amount in pair:
			if typeof(amount) not in [TYPE_INT,TYPE_FLOAT] or !is_finite(float(amount)):return false
			# The automatic cutting threshold is not a storage cap.
			if key=="wood" and amount<0:return false
	for lot in town.groves:
		if !on_chart(lot.p,span):return false
	for site in town.sites:
		if !on_chart(site.p,span):return false
		for jig in site.get("repair_jigs",{}).values():
			if !on_chart(jig.foot,span):return false
	return true

static func on_chart(p,span):
	return p is Vector2 and p.is_finite() and absf(p.x)<=span*.5+.001 and absf(p.y)<=span*.25-7.+.001

static func restore(g,data):
	if g.stage_index!=data.get("stage_index",-1):return false
	if g.stage_index<0:return true
	if !g.mission or !data.has("mission"):return false
	if !g.mission.restore(data.mission):return false
	# A green escort may accompany the caravan before the four armies
	# meet. Its population exemption is saved with the actor. Rebuild only
	# the cloth here, leaving the global count and trained units untouched.
	for u in g.units:
		if !u.team and u.get("mustered",false) and !u.has("front") and !u.get("trance",0):
			g.combat.front(u,2)
	return true
