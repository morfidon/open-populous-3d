extends "res://safe_slot.gd"

# Store story progress separately from build-local sandbox saves.
# An incompatible campaign generation can use a new checkpoint epoch
# without losing victories or replacing another release's checkpoint.
const EPOCH=3

func _init():
	super()
	if !directory.is_empty():directory=directory.get_base_dir()+"/Campaign"
	write_enabled=!directory.is_empty()

func path(slot,which):
	if slot=="progress":return super.path(slot,which)
	if slot!="campaign" or directory.is_empty() or which<0 or which>=NAMES.size():return ""
	return directory.path_join("checkpoint-"+str(EPOCH)+"."+NAMES[which]+".tide")

# Read only the old packet envelope. Its terrain and chapter rules
# belong to the previous player and must never enter this save worker.
func has_earlier_checkpoint(cutoffs,retired):
	if diagnostic or !write_enabled or EPOCH<2:return false
	for epoch in range(1,EPOCH):
		for suffix in NAMES:
			var file=directory.path_join("checkpoint-"+str(epoch)+"."+suffix+".tide")
			var earlier=inspect(file,"campaign",false)
			if earlier.get("sequence",0)>cutoffs.get(epoch,0) and earlier.ticket!=retired:return true
	return false

func publish(slot,payload,latest,validate=null):
	if slot not in ["campaign","progress"]:return {"error":"Unknown campaign slot."}
	return super.publish(slot,payload,latest,validate)
