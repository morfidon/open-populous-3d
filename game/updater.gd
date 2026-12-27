extends Node

# Looks for the newest release on GitHub and puts it in the place of this one.
# It only reads public pages, and sends nothing but the request itself.
#
# The new version is unpacked beside the old one. Then the new version itself
# moves in. A download that is damaged, or a build that does not run on this
# computer, never touches the game that works.
signal changed

const REPO="retrortsgaming/open-populous-3d"
const PAGE="https://github.com/"+REPO+"/releases/latest"
const PACKAGE={"Windows":"OpenPopulous3D-windows.zip","Linux":"OpenPopulous3D-linux.zip","macOS":"OpenPopulous3D-macos.zip"}
const PLAYER={"Windows":"OpenPopulous3D.exe","Linux":"OpenPopulous3D.x86_64","macOS":"OpenPopulous3D.app"}
const STAGE="OpenPopulous3D-update"
const FRESH=".new"
const LIMIT=2000000000

var state="idle" # idle, checking, latest, found, working, ready, failed
var note=""
var rate=-1.
var offer={}
var cancelled=false
var retry=false # after a failure: may the same update be tried again?
var stuck=false # the old version could not be put back
var closing=false
var hands=[]
var api="https://api.github.com/repos/"+REPO+"/releases/latest"
var files="https://github.com/"+REPO+"/releases/download/"
var system=OS.get_name()
var current=str(ProjectSettings.get_setting("application/config/version","0.0.0"))

func _init():
	# The tests of a build bring their own small server on this computer.
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--update-feed=http://127.0.0.1:"):
			var port=word.get_slice(":",2)
			if port.is_valid_int():
				api="http://127.0.0.1:%d/latest"%int(port)
				files="http://127.0.0.1:%d/download/"%int(port)

# Leaving the page waits for the file work, which still uses this node.
func _exit_tree():
	cancelled=true
	closing=true
	for hand in hands:hand.wait_to_finish()
	hands.clear()

# Small files whose age says that somebody is at work.
static func touch(path:String):
	var file=FileAccess.open(path,FileAccess.WRITE)
	if file:file.store_8(1)

static func recent(path:String,seconds:float)->bool:
	return FileAccess.file_exists(path) and absf(Time.get_unix_time_from_system()-FileAccess.get_modified_time(path))<seconds

# A match that is running keeps this file fresh.
static func match_file(home:String)->String:
	return "user://running-"+home.md5_text()

# True while a new version is moving in beside this one.
func installing()->bool:
	var exe=OS.get_executable_path()
	var here=place(exe,system)
	return !here.is_empty() and staged(exe,system).is_empty() and recent(here.home.path_join(STAGE).path_join("busy"),30.)

func tell(now,text,part=-1.):
	state=now
	note=text
	rate=part
	changed.emit()

static func parts(text:String)->Array:
	var rule=RegEx.create_from_string("^v?(\\d{1,4})\\.(\\d{1,4})\\.(\\d{1,4})$")
	var hit=rule.search(text)
	return [] if hit==null else [int(hit.get_string(1)),int(hit.get_string(2)),int(hit.get_string(3))]

static func newer(there:String,here:String)->bool:
	var a=parts(there)
	var b=parts(here)
	return !a.is_empty() and !b.is_empty() and a>b

# Reads the answer of GitHub. The address is never taken from it, only the
# version, the size and the checksum.
static func read_offer(data,package:String,here:String)->Dictionary:
	if !(data is Dictionary) or data.get("draft",false) or data.get("prerelease",false):return {}
	var tag=str(data.get("tag_name",""))
	if !newer(tag,here):return {}
	var assets=data.get("assets",[])
	if !(assets is Array):return {}
	for item in assets:
		if !(item is Dictionary) or str(item.get("name",""))!=package:continue
		var digest=str(item.get("digest",""))
		var bytes=int(item.get("size",0))
		if !digest.begins_with("sha256:") or digest.length()!=71 or !digest.substr(7).is_valid_hex_number():return {}
		if bytes<=0 or bytes>LIMIT:return {}
		return {"tag":tag,"version":tag.trim_prefix("v"),"size":bytes,"sha":digest.substr(7).to_lower(),"package":package}
	return {}

func check():
	if state in ["checking","working","ready"]:return
	offer={}
	tell("checking","")
	var ask=HTTPRequest.new()
	ask.timeout=9.
	ask.body_size_limit=1048576
	ask.max_redirects=3
	add_child(ask)
	if ask.request(api,["User-Agent: OpenPopulous3D/"+current,"Accept: application/vnd.github+json"])!=OK:
		ask.queue_free()
		tell("failed","Offline. Your game is ready to play.")
		return
	var reply=await ask.request_completed
	ask.queue_free()
	if reply[0]!=HTTPRequest.RESULT_SUCCESS:tell("failed","Offline. Your game is ready to play.")
	elif reply[1]==404:tell("latest","No newer version yet.")
	elif reply[1]!=200:tell("failed","GitHub is busy. Try again later.")
	else:
		var data=JSON.parse_string(reply[3].get_string_from_utf8())
		offer=read_offer(data,PACKAGE.get(system,""),current)
		if offer.is_empty():tell("latest","You have the newest version.")
		else:tell("found","Version "+offer.version+" is ready to download, "+str(ceili(offer.size/1048576.))+" MB.")

# Where this game lives: the folder, and what in it belongs to the game.
static func place(exe:String,system:String)->Dictionary:
	exe=exe.replace("\\","/")
	if system=="macOS":
		var cut=exe.rfind(".app/Contents/MacOS/")
		if cut<0:return {}
		var app=exe.substr(0,cut+4)
		return {"home":app.get_base_dir(),"player":app.get_file(),"root":app.get_base_dir()}
	return {"home":exe.get_base_dir(),"player":exe.get_file(),"root":exe.get_base_dir()}

# The same for a new version that still waits in the update folder.
static func staged(exe:String,system:String)->Dictionary:
	var here=place(exe,system)
	if here.is_empty():return {}
	var fresh=here.root if system=="macOS" else here.root.get_base_dir()
	if fresh.get_file()!="new" or fresh.get_base_dir().get_file()!=STAGE:return {}
	here.stage=fresh.get_base_dir()
	here.target=here.stage.get_base_dir()
	return here

func obstacle()->String:
	retry=false
	if OS.has_feature("editor") or !PACKAGE.has(system):return "Get the new version from the download page."
	var here=place(OS.get_executable_path(),system)
	if here.is_empty() or here.player!=PLAYER[system]:return "The game was renamed. Get the new version from the download page."
	if "/AppTranslocation/" in here.home:return "Drag OpenPopulous3D.app itself, not its folder, to Applications. Open it there, then update."
	if installing():return "An update is being installed. Wait a moment."
	if recent(match_file(here.home),15.):
		retry=true
		return "The game is open in another window. Close it, then update."
	var stage=here.home.path_join(STAGE)
	remove(stage)
	if DirAccess.make_dir_absolute(stage)!=OK:return "This folder is read-only. Move the game to another folder, then update."
	var door=DirAccess.open(stage)
	if door==null:return "This folder is read-only. Move the game to another folder, then update."
	if door.get_space_left()<offer.size*4:
		retry=true
		return "Free up %d GB on this drive, then try again."%ceili(offer.size*4/1073741824.)
	return ""

func cancel():
	cancelled=true

func fail(text,again=true):
	retry=again
	wipe(place(OS.get_executable_path(),system).get("home",""))
	tell("failed",text)
	return false

func install()->bool:
	if offer.is_empty() or state=="working":return false
	var stop=obstacle()
	if stop!="":
		tell("failed",stop)
		return false
	cancelled=false
	var home=place(OS.get_executable_path(),system).home
	var stage=home.path_join(STAGE)
	var zip=stage.path_join("package.zip")
	tell("working","Downloading version "+offer.version,.0)
	var load=HTTPRequest.new()
	load.use_threads=true
	load.download_file=zip
	load.download_chunk_size=262144
	load.body_size_limit=int(offer.size)
	add_child(load)
	var box=[]
	load.request_completed.connect(func(result,code,_head,_body):box.append([result,code]))
	if load.request(files+offer.tag+"/"+offer.package,["User-Agent: OpenPopulous3D/"+current])!=OK:
		load.queue_free()
		return fail("The download did not start. Your game is unchanged.")
	var last=-1
	var moved=Time.get_ticks_msec()
	while box.is_empty():
		await get_tree().process_frame
		var bytes=load.get_downloaded_bytes()
		if bytes!=last:
			last=bytes
			moved=Time.get_ticks_msec()
			tell("working","Downloading version "+offer.version,.8*clampf(float(bytes)/offer.size,.0,1.))
		if cancelled or Time.get_ticks_msec()-moved>45000:
			load.cancel_request()
			load.queue_free()
			await get_tree().process_frame
			return fail("Update stopped. Your game is unchanged." if cancelled else "The download stopped. Your game is unchanged.")
	load.queue_free()
	if box[0]!=[HTTPRequest.RESULT_SUCCESS,200]:return fail("The download did not finish. Your game is unchanged.")
	tell("working","Checking the download",.82)
	var answer=await aside(prepare.bind(zip,stage.path_join("new"),offer.size,offer.sha))
	if cancelled:return fail("Update stopped. Your game is unchanged.")
	if answer!="":return fail(answer)
	DirAccess.remove_absolute(zip)
	# From here the new version works alone.
	var player=stage.path_join("new").path_join(PLAYER[system] if system=="macOS" else "OpenPopulous3D/"+PLAYER[system])
	var words=["--","--finish-update"]
	if DisplayServer.get_name()=="headless":words=["--headless","--","--finish-update"]
	# A match may have been started during the download.
	if recent(match_file(home),15.):return fail("The game is open in another window. Close it, then update.")
	touch(stage.path_join("busy"))
	var child=OS.create_process(engine(player),words)
	if child<=0:return fail("The new version did not start. Your game is unchanged.",false)
	tell("ready","Installing version "+offer.version,.97)
	# Linux and macOS only tell afterwards that a program could not start.
	var began=Time.get_ticks_msec()
	var code=-1 # still running
	while code==-1 and Time.get_ticks_msec()-began<3000:
		await get_tree().process_frame
		code=OS.get_process_exit_code(child)
	if code!=-1 and code!=0:return fail("The new version did not start. Your game is unchanged.",false)
	return true

# File work runs beside the picture, so the window keeps answering.
func aside(work:Callable):
	var hand=Thread.new()
	if hand.start(work)!=OK:return work.call()
	hands.append(hand)
	while hand.is_alive():await get_tree().process_frame
	hands.erase(hand)
	return hand.wait_to_finish()

func prepare(zip:String,to:String,bytes:int,sha:String)->String:
	var file=FileAccess.open(zip,FileAccess.READ)
	if file==null or file.get_length()!=bytes:return "The download is incomplete. Your game is unchanged."
	var sum=HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	while file.get_position()<bytes:
		if cancelled:return "stop"
		sum.update(file.get_buffer(mini(8388608,bytes-file.get_position())))
	file.close()
	if sum.finish().hex_encode()!=sha:return "The download is damaged. Your game is unchanged."
	tell.call_deferred("working","Unpacking",.88)
	remove(to)
	if DirAccess.make_dir_recursive_absolute(to)!=OK:return "Could not unpack the update. Your game is unchanged."
	if system=="macOS":
		if OS.execute("/usr/bin/ditto",["-x","-k",zip,to])!=0:return "Could not unpack the update. Your game is unchanged."
		return "" if DirAccess.dir_exists_absolute(to.path_join(PLAYER.macOS)) else "The update is not complete. Your game is unchanged."
	var reader=ZIPReader.new()
	if reader.open(zip)!=OK:return "Could not unpack the update. Your game is unchanged."
	for name in reader.get_files():
		if cancelled:
			reader.close()
			return "stop"
		if !clean_name(name):
			reader.close()
			return "The update is not valid. Your game is unchanged."
		var path=to.path_join(name)
		if name.ends_with("/"):
			DirAccess.make_dir_recursive_absolute(path)
			continue
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var body=reader.read_file(name)
		var out=FileAccess.open(path,FileAccess.WRITE)
		if out==null or !out.store_buffer(body):
			reader.close()
			return "The drive is full or read-only. Your game is unchanged."
		out.close()
		if system=="Linux" and name.get_extension() in ["x86_64","so"]:FileAccess.set_unix_permissions(path,0x1ED)
	reader.close()
	var folder=to.path_join("OpenPopulous3D")
	if !FileAccess.file_exists(folder.path_join(PLAYER[system])) or !FileAccess.file_exists(folder.path_join("OpenPopulous3D.pck")):return "The update is not complete. Your game is unchanged."
	return ""

# Every file belongs under one folder, and none may climb out of it.
static func clean_name(name:String)->bool:
	if !name.begins_with("OpenPopulous3D/") or "\\" in name or ":" in name or name.length()>240:return false
	for step in name.trim_suffix("/").split("/"):
		if step in ["",".",".."]:return false
	return true

# --- the new version, still in the update folder, moves in ---

func finish()->bool:
	var here=staged(OS.get_executable_path(),system)
	if here.is_empty() or here.player!=PLAYER.get(system,""):
		tell("failed","This is not an update.")
		return false
	tell("working","Installing version "+current,.2)
	# The old version sees this file, and leaves the update folder alone.
	var busy=here.stage.path_join("busy")
	touch(busy)
	var beat=Timer.new()
	beat.timeout.connect(func():touch(busy))
	add_child(beat)
	beat.start(1.)
	var problem=await aside(move_in.bind(here))
	beat.free()
	DirAccess.remove_absolute(busy)
	if problem!="":
		tell("failed",problem)
		return false
	tell("ready","Version "+current+" is installed.",1.)
	return true

func move_in(here:Dictionary)->String:
	var items=[here.player] if system=="macOS" else listing(here.root)
	# The data and the player go first and next to each other: the old game
	# cannot start between those two steps, so they are kept short.
	if system!="macOS":
		for name in [here.player,"OpenPopulous3D.pck"]:
			items.erase(name)
			items.push_front(name)
	var old=here.stage.path_join("old")
	# An earlier try may have been cut off. Bring back what is missing.
	for name in items:
		if exists(old.path_join(name)) and !exists(here.target.path_join(name)):DirAccess.rename_absolute(old.path_join(name),here.target.path_join(name))
	remove(old)
	DirAccess.make_dir_recursive_absolute(old)
	for i in items.size():
		var to=here.target.path_join(items[i]+FRESH)
		remove(to)
		if !copy(here.root.path_join(items[i]),to):
			for name in items:remove(here.target.path_join(name+FRESH))
			return "The drive is full or read-only. The old version is unchanged."
		tell.call_deferred("working","Installing version "+current,.2+.6*(i+1.)/items.size())
	# The old version may still be closing. Windows holds its files until then.
	var left=items.duplicate()
	for attempt in 240:
		if swap(here.target,old,left):return ""
		if closing:break
		OS.delay_msec(250)
	for attempt in 240:
		if undo(here.target,old,items):
			for name in items:remove(here.target.path_join(name+FRESH))
			return "The old version is still open. Close it and update again."
		OS.delay_msec(250)
	stuck=true
	return "The update could not finish. Your old files are in "+STAGE+"/old."

# One file at a time: the old one out, the new one in. 'left' keeps what is
# still to do, so the next try goes on where this one stopped.
static func swap(target:String,old:String,left:Array)->bool:
	while !left.is_empty():
		var path=target.path_join(left[0])
		var back=old.path_join(left[0])
		if exists(path) and DirAccess.rename_absolute(path,back)!=OK:return false
		if DirAccess.rename_absolute(path+FRESH,path)!=OK:
			# The old one waits in its place. If that fails too, the next try
			# finds the place empty and only brings the new one in.
			if exists(back) and !exists(path):DirAccess.rename_absolute(back,path)
			return false
		left.pop_front()
	return true

# Puts every old file back. True only when all of them are.
static func undo(target:String,old:String,items:Array)->bool:
	var good=true
	for name in items:
		var path=target.path_join(name)
		var back=old.path_join(name)
		if !exists(back):continue
		if exists(path) and DirAccess.rename_absolute(path,path+FRESH)!=OK:good=false
		elif DirAccess.rename_absolute(back,path)!=OK:good=false
	return good

func copy(from:String,to:String)->bool:
	if system=="macOS":return OS.execute("/usr/bin/ditto",[from,to])==0
	if DirAccess.dir_exists_absolute(from):
		if DirAccess.make_dir_recursive_absolute(to)!=OK:return false
		for name in listing(from):
			if !copy(from.path_join(name),to.path_join(name)):return false
		return true
	if DirAccess.copy_absolute(from,to)!=OK:return false
	if system=="Linux":FileAccess.set_unix_permissions(to,FileAccess.get_unix_permissions(from))
	var a=FileAccess.open(from,FileAccess.READ)
	var b=FileAccess.open(to,FileAccess.READ)
	return a!=null and b!=null and a.get_length()==b.get_length()

static func exists(path:String)->bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)

static func listing(path:String)->Array:
	var door=DirAccess.open(path)
	if door==null:return []
	door.include_hidden=true
	return Array(door.get_files())+Array(door.get_directories())

# On a Mac the program sits inside the app. Started directly it needs no help
# from the desktop, and works the same without a screen.
static func engine(player:String)->String:
	return player.path_join("Contents/MacOS/OpenPopulous3D") if player.ends_with(".app") else player

# Starts the version that now sits in the right place.
func restart(words:Array)->bool:
	var here=staged(OS.get_executable_path(),system)
	if here.is_empty():return false
	var head=["--headless"] if DisplayServer.get_name()=="headless" else []
	return OS.create_process(engine(here.target.path_join(here.player)),head+["--"]+words)>0

# Clears the update folder and half-made copies. Called by the version in place.
func tidy():
	var here=place(OS.get_executable_path(),system)
	if here.is_empty() or OS.has_feature("editor") or !staged(OS.get_executable_path(),system).is_empty():return
	if !DirAccess.dir_exists_absolute(here.home.path_join(STAGE)) or installing():return
	await aside(func():
		# A swap that was cut off can leave a place empty. The new file goes in.
		for name in listing(here.home):
			if name.ends_with(FRESH) and !exists(here.home.path_join(name.trim_suffix(FRESH))):DirAccess.rename_absolute(here.home.path_join(name),here.home.path_join(name.trim_suffix(FRESH)))
		for i in 40:
			if wipe(here.home) or closing:return
			OS.delay_msec(250))

static func wipe(home:String)->bool:
	if home=="":return true
	var stage=home.path_join(STAGE)
	for name in listing(stage.path_join("new/OpenPopulous3D"))+PLAYER.values()+["OpenPopulous3D.pck"]:remove(home.path_join(name+FRESH))
	if DirAccess.dir_exists_absolute(stage):remove(stage)
	return !DirAccess.dir_exists_absolute(stage)

static func remove(path:String):
	# Only what this file made itself.
	if !(STAGE in path or path.ends_with(FRESH)):return
	# A link in this place is not ours: take the link away, never what it points to.
	var around=DirAccess.open(path.get_base_dir())
	if around!=null and around.is_link(path):
		around.remove(path)
		return
	if DirAccess.dir_exists_absolute(path):
		var door=DirAccess.open(path)
		if door==null:return
		for name in listing(path):
			if door.is_link(name):door.remove(name)
			else:remove_inside(path.path_join(name))
		DirAccess.remove_absolute(path)
	elif FileAccess.file_exists(path):DirAccess.remove_absolute(path)

static func remove_inside(path:String):
	if DirAccess.dir_exists_absolute(path):
		var door=DirAccess.open(path)
		if door==null:return
		for name in listing(path):
			if door.is_link(name):door.remove(name)
			else:remove_inside(path.path_join(name))
	DirAccess.remove_absolute(path)
