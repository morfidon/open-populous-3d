extends RefCounted

# A permanent, small record of the cleared campaign prefix. The larger
# in-mission snapshot uses the regular archive worker and its own files.
const StoryBank=preload("res://chapter_bank.gd")
const LEVELS=10
const VERSION=1
const STORY="openpopulous3d-story"
var g
var bank
var completed=0
# Choices the later missions remember. Never makes one of them harder.
var memory={}
var retired=PackedByteArray()
var cutoffs={}
var receipt={}
var pending=false
var timer=.0
var warning=""
var protected_profile=false
var earlier_checkpoint=false
var diagnostic_level=-1

func _init(game):
	g=game
	bank=game.archive.campaign_bank
	read_progress()
	if !protected_profile and !g.archive.recent.has("campaign") and !g.archive.errors.has("campaign"):
		earlier_checkpoint=bank.has_earlier_checkpoint(cutoffs,retired)

static func valid(data):
	if !(data is Dictionary) or data.get("story")!=STORY:return false
	if typeof(data.get("version"))!=TYPE_INT or data.version!=VERSION:return false
	if typeof(data.get("completed"))!=TYPE_INT or data.completed<0 or data.completed>LEVELS:return false
	if !(data.get("retired") is PackedByteArray) or data.retired.size() not in [0,32]:return false
	var limits=data.get("cutoffs",{})
	if !(limits is Dictionary) or limits.size()>256:return false
	for epoch in limits:
		if typeof(epoch)!=TYPE_INT or epoch<1 or epoch>999999:return false
		if typeof(limits[epoch])!=TYPE_INT or limits[epoch]<0 or limits[epoch]>9007199254740991:return false
	return !data.has("memory") or preload("res://voyage_save.gd").valid_memory(data.memory)

func remember(values):
	if g.trial_run and !bank.diagnostic:return
	if preload("res://voyage_save.gd").valid_memory(values):memory.merge(values,true)

func retirement():
	return cutoffs.get(StoryBank.EPOCH,0)

func retire(checkpoint):
	var through=maxi(checkpoint.get("sequence",0),checkpoint.get("seen",0))
	if through>retirement():
		retired=checkpoint.get("ticket",PackedByteArray()).duplicate()
		cutoffs[StoryBank.EPOCH]=through

func read_progress(merge=false):
	receipt={}
	protected_profile=false
	if !bank.write_enabled:
		if !bank.diagnostic:warning="Cannot find the campaign folder. Progress is in memory only."
		return
	var rows=bank.scan("progress")
	# Inspect both copies before choosing one. An older valid copy can
	# coexist with an unsupported future revision written afterwards.
	for row in rows:
		var newer=row.get("error","")=="Incompatible save version."
		if row.has("data") and row.data.get("story")==STORY:
			newer=newer or (typeof(row.data.get("version"))==TYPE_INT and row.data.version>VERSION)
		if newer:
			protected_profile=true
			warning="Open the newer version to save campaign progress."
			return
	var high=0
	for row in rows:
		high=maxi(high,row.get("sequence",0))
		if !row.has("data") or !valid(row.data):continue
		receipt={"sequence":row.sequence,"which":row.which,"ticket":row.ticket,"seen":high}
		if merge:
			completed=maxi(completed,row.data.completed)
			for epoch in row.data.get("cutoffs",{}):
				cutoffs[epoch]=maxi(cutoffs.get(epoch,0),row.data.cutoffs[epoch])
		else:
			completed=row.data.completed
			retired=row.data.retired
			cutoffs=row.data.get("cutoffs",{}).duplicate()
			memory=row.data.get("memory",{}).duplicate()
		break

func snapshot():
	return {"story":STORY,"version":VERSION,"completed":completed,"retired":retired.duplicate(),"cutoffs":cutoffs.duplicate(),"memory":memory.duplicate()}

func flush():
	if !pending:return true
	if !bank.write_enabled and bank.diagnostic:
		pending=false
		return true
	read_progress(true)
	var result={} if protected_profile else bank.publish("progress",snapshot(),receipt,valid)
	if !result.has("sequence"):
		var message=warning if protected_profile else "Campaign progress is in memory only. "+result.get("error","")
		if message!=warning or timer<=.0:g.archive.notice(message)
		warning=message
		timer=8.
		return false
	receipt=result
	# Two separate verified writes protect the latest unlock even if a
	# later disk fault damages the most recently written generation.
	var backup=bank.publish("progress",snapshot(),receipt,valid)
	if backup.has("sequence"):receipt=backup
	elif bank.diagnostic:print("CHRONICLE single profile copy ",backup.get("error",""))
	pending=false
	timer=.0
	warning=""
	return true

func tick(dt):
	if !pending or g.state in ["play","pause"] or protected_profile:return
	timer-=dt
	if timer<=.0:flush()

func unlocked(id):
	return typeof(id)==TYPE_INT and id>=0 and id<LEVELS and (id<=completed or id==diagnostic_level)

func earned(id):
	return typeof(id)==TYPE_INT and id>=0 and id<completed

func next_id():
	return mini(completed,LEVELS-1)

func start(id,practice=false):
	if practice:
		if typeof(id)!=TYPE_INT or id<0 or id>=LEVELS or !g.atlas.practice_picker():return false
	elif !unlocked(id):return false
	g.stage_index=id
	g.trial_run=practice
	return true

func retry():
	if g.stage_index<0 or g.booting:return false
	return g.atlas.launch(g.stage_index)

func finish(id,won):
	if id!=g.stage_index or !unlocked(id) or !won or g.trial_run or g.testing:return false
	if diagnostic_level>=0:return false
	# A checkpoint write may still be in flight on the last simulation
	# tick. Retire this expedition and all its older backups only if
	# the most recent checkpoint belongs to this mission.
	if g.archive.pending_slot=="campaign":g.archive.join()
	var previous=g.archive.recent.get("campaign")
	if previous and previous.get("stage",-1)==id:retire(previous)
	completed=maxi(completed,id+1)
	pending=true
	return flush()

func can_continue(row):
	if !(row is Dictionary) or !unlocked(row.get("stage",-1)):return false
	if row.get("sequence",0)<=retirement():return false
	return retired.is_empty() or retired!=row.get("ticket")

func resumable():
	return g.archive.available("campaign") and can_continue(g.archive.recent.get("campaign"))

func resume_label():
	if g.archive.pending_slot=="campaign":return "Saving..."
	if g.archive.errors.has("campaign"):return "Unreadable"
	var row=g.archive.recent.get("campaign")
	return row.label if can_continue(row) else "Empty"

func resume():
	return resumable() and g.archive.restore("campaign")

func before_leave():
	if !g.settings.autosave or g.stage_index<0 or g.trial_run or g.testing:return
	if g.state not in ["play","pause"] or g.booting or g.archive.restoring:return
	if g.archive.writer:g.archive.join()
	if !g.archive.discard_confirmed and g.archive.can_save() and g.archive.dirty():g.archive.save("auto")

# Diagnostic accounts are independent of normal sandbox and campaign
# saves. Reinitializing publishes one new generation. It never deletes
# files or edits an ordinary profile.
func reset_test():
	if !bank.diagnostic or !bank.write_enabled or !OS.get_cmdline_user_args().has("campaign_slots"):return false
	if g.archive.writer or g.archive.restoring or g.state!="menu":return false
	var args=OS.get_cmdline_user_args()
	if args.has("full_walk") and !(args.has("mode=campaign_trial") and args.has("stage=0")):return false
	diagnostic_level=-1
	var checkpoint=g.archive.recent.get("campaign",{})
	retire(checkpoint)
	completed=0
	var result=bank.publish("progress",snapshot(),receipt,valid)
	if !result.has("sequence"):return false
	pending=false
	read_progress()
	return completed==0 and !resumable()

func test_stage(id):
	if !bank.diagnostic or !bank.write_enabled or !OS.get_cmdline_user_args().has("campaign_slots"):return false
	if OS.get_cmdline_user_args().has("full_walk"):return false
	var modes=["mode=campaign_trial","mode=cinema_trial","mode=battle_bench","mode=crowd_trial"]
	if !Array(OS.get_cmdline_user_args()).any(func(x):return x in modes) or typeof(id)!=TYPE_INT or id<0 or id>=LEVELS:return false
	diagnostic_level=id
	return true
