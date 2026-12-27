extends RefCounted

# A slot has two independently readable generations. Write to a sibling,
# verify it from disk, then replace only the older generation. A torn write,
# interrupted rename, disconnect or failed verification leaves the last good
# generation alone. User data is never read from the working directory.
const MAGIC="OPTIDE03"
const VERSION=3
const MAX_BYTES=12*1024*1024
const HEADER=32
const DIGEST=32
const SLOTS=["manual","auto","settings","campaign","progress","location","playlist"]
const NAMES=["a","b"]
const BUSY="Could not read the file."
var directory=""
var diagnostic=false
var write_enabled=false

# One place per player: next to the other programs' data on Windows, in the
# usual application folder on macOS and Linux.
static func home()->String:
	var base=""
	if OS.get_name()=="Windows":
		base=OS.get_environment("LOCALAPPDATA")
		if base.is_empty() and OS.has_environment("USERPROFILE"):base=OS.get_environment("USERPROFILE").path_join("AppData/Local")
	if base.is_empty():base=OS.get_data_dir()
	return "" if base.is_empty() else base.replace("\\","/").trim_suffix("/")+"/OpenPopulous3D"

func _init():
	diagnostic=OS.get_cmdline_user_args().has("--test-run")
	# A test run never touches the saves of a player.
	if !diagnostic and !home().is_empty():directory=home()+"/Saves"
	write_enabled=!directory.is_empty()

func path(slot,which):
	if directory.is_empty() or slot not in SLOTS or which<0 or which>=NAMES.size():return ""
	return directory.path_join(slot+"."+NAMES[which]+".tide")

func checksum(body):
	var digest=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(body)
	return digest.finish()

# A later game feature might put a mesh or a callback inside an order.
# Refuse accidentally captured engine handles before encoding the worker
# payload. Packed image buffers remain a constant-time check.
static func detached(value,depth=0):
	if depth>64:return false
	match typeof(value):
		TYPE_OBJECT,TYPE_RID,TYPE_CALLABLE,TYPE_SIGNAL:return false
		TYPE_ARRAY:
			for item in value:
				if !detached(item,depth+1):return false
		TYPE_DICTIONARY:
			for key in value:
				if !detached(key,depth+1) or !detached(value[key],depth+1):return false
	return true

func encode(slot,data,sequence):
	if slot not in SLOTS or sequence<1 or !(data is Dictionary) or data.is_empty() or !detached(data):return PackedByteArray()
	var raw=var_to_bytes(data)
	if raw.is_empty() or raw.size()>MAX_BYTES:return PackedByteArray()
	var block=raw.compress(FileAccess.COMPRESSION_FASTLZ)
	if block.is_empty() or block.size()>MAX_BYTES:return PackedByteArray()
	var buf=MAGIC.to_ascii_buffer()
	buf.resize(HEADER)
	buf.encode_u32(8,VERSION)
	buf.encode_u32(12,SLOTS.find(slot))
	buf.encode_s64(16,sequence)
	buf.encode_u32(24,raw.size())
	buf.encode_u32(28,block.size())
	buf.append_array(block)
	buf.append_array(checksum(buf))
	return buf

func inspect(file,slot,read_payload=true):
	if file=="" or !FileAccess.file_exists(file):return {}
	var input=FileAccess.open(file,FileAccess.READ)
	if !input:return {"error":BUSY}
	var length=input.get_length()
	if length<HEADER+DIGEST+1 or length>MAX_BYTES+HEADER+DIGEST:
		input.close()
		return {"error":"Incomplete save."}
	var body=input.get_buffer(length-DIGEST)
	var digest=input.get_buffer(DIGEST)
	input.close()
	if body.size()+DIGEST!=length or checksum(body)!=digest:return {"error":"Damaged save."}
	if body.slice(0,8).get_string_from_ascii()!=MAGIC or body.decode_u32(8)!=VERSION:
		return {"error":"Incompatible save version."}
	var sequence=body.decode_s64(16)
	var original=body.decode_u32(24)
	var count=body.decode_u32(28)
	if body.decode_u32(12)!=SLOTS.find(slot) or sequence<1 or sequence>=9223372036854775806:
		return {"error":"Wrong save slot."}
	if count!=body.size()-HEADER or original<1 or original>MAX_BYTES:return {"error":"Invalid save size."}
	var result={"sequence":sequence,"bytes":length,"ticket":digest}
	if read_payload:
		var raw=body.slice(HEADER).decompress(original,FileAccess.COMPRESSION_FASTLZ)
		if raw.size()!=original:return {"error":"Damaged save."}
		# Deliberately use the Variant reader that rejects serialized objects.
		var data=bytes_to_var(raw)
		if !(data is Dictionary) or data.is_empty() or !detached(data):return {"error":"Invalid save data."}
		result.data=data
	return result

func scan(slot):
	var result=[]
	for which in 2:
		var record=inspect(path(slot,which),slot)
		if record.is_empty():continue
		record.which=which
		record.modified=FileAccess.get_modified_time(path(slot,which))
		result.append(record)
	result.sort_custom(func(a,b):return a.get("sequence",0)>b.get("sequence",0))
	return result

func publish(slot,payload,latest,validate=null):
	if !write_enabled or slot not in SLOTS:return {"error":"Cannot find the save folder."}
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:return {"error":"Cannot open the save folder."}
	var dir=DirAccess.open(directory)
	if !dir:return {"error":"Save folder unavailable."}
	if dir.get_space_left()<(128*1024*1024*1024 if diagnostic else MAX_BYTES*3):return {"error":"Free up space on the save drive."}
	# Another running copy may have advanced either slot since the title
	# scan. Allocate from disk, leaving the last good generation in place.
	# "seen" also accounts for a newer but schema-incompatible payload.
	var known=latest.get("sequence",0)
	var seen=maxi(known,latest.get("seen",0))
	var anchor=-1
	var newest=0
	var on_disk=1
	var tickets=[]
	for candidate in 2:
		var old=inspect(path(slot,candidate),slot,false)
		if old.get("error")==BUSY:return {"error":"Save files are busy. Previous save kept."}
		tickets.append(old.get("ticket"))
		if old.get("sequence",0)>newest:
			on_disk=candidate
			newest=old.sequence
		if candidate==latest.get("which") and known>0 and old.get("sequence")==known:
			if old.ticket==latest.get("ticket",old.ticket):anchor=candidate
	# The last remembered file can disappear or become damaged while
	# playing. Protect whichever verified copy actually remains on disk.
	# Never replace a newer permanent unlock with stale progress.
	if slot=="progress" and newest>seen:return {"error":"Campaign changed. Trying again."}
	if anchor<0 or newest>seen:anchor=on_disk
	var sequence=maxi(seen,newest)+1
	if sequence>=9223372036854775806:return {"error":"Save generation limit reached."}
	var which=1-anchor
	var destination=path(slot,which)
	var work=destination+".part"
	var packed=encode(slot,payload,sequence)
	if packed.is_empty():return {"error":"Could not encode save. Previous save kept."}
	var file=FileAccess.open(work,FileAccess.WRITE)
	if !file:return {"error":"Cannot write to the save folder."}
	file.store_buffer(packed)
	file.flush()
	var ok=file.get_error()==OK and file.get_position()==packed.size()
	file.close()
	if !ok:return {"error":"Write failed. Previous save kept."}
	var ticket=packed.slice(packed.size()-DIGEST)
	var check=inspect(work,slot,validate!=null)
	if check.get("sequence",0)!=sequence or check.get("ticket")!=ticket:return {"error":"Readback failed. Previous save kept."}
	# Game saves are audited using the same schema the loader uses. Test
	# fixtures and preference files have their own independent formats.
	if validate!=null:
		var started=Time.get_ticks_usec()
		var pass_schema=validate.call(check.data)
		if diagnostic:print("ARCHIVE schema_us=",Time.get_ticks_usec()-started," worker=",OS.get_thread_caller_id()!=OS.get_main_thread_id()," accepted=",pass_schema)
		if pass_schema!=true:return {"error":"Save check failed. Previous save kept."}
		check.erase("data")
	# Never replace a different generation from the one inspected above.
	for candidate in 2:
		var current=inspect(path(slot,candidate),slot,false)
		if current.get("error")==BUSY or current.get("ticket")!=tickets[candidate]:
			return {"error":"Save files changed. Try again."}
	# The other generation remains intact, including on filesystems where
	# replacing the destination is implemented as an unlink followed by rename.
	if DirAccess.rename_absolute(work,destination)!=OK:return {"error":"Rename failed. Previous save kept."}
	var saved=inspect(destination,slot,false)
	if saved.get("sequence",0)!=sequence or saved.get("ticket")!=ticket:return {"error":"Save check failed. Previous save kept."}
	if diagnostic and validate!=null:saved.worker=OS.get_thread_caller_id()
	saved.which=which
	return saved
