extends Node

# Present the same artwork as the native splash before the main script,
# 3D assets or the generator can stall a first draw.
const DECK=["oak","tree","fern","stones","spire","air","beacon","guardcast","guardidle","guardrun","house","keepercast","keeperidle","keeperrun","lantern","longhouse","oracle","sanctum","shrine","skiff","stockade"]
const SCENE="res://main.tscn"
# Shared with Harbour.OnPaint after the child process starts. The loading
# bar stays tied to model and scene completions, independent of wave speed.
const NATIVE_HANDOFF=.20
const SCENE_LOADING=.22
# Only one thread walks the script graph. These independent resource
# archives contain no scripts, so decoding them can overlap the reader.
const CARGO=["sound/foley.tres","sound/season.tres","sound/island.tres","sound/drift.tres","sound/interactions.tres","sound/sidebar.tres","sound/pack.tres","sound/encounters.tres","courses.tres","detail_copse.res","detail_scree.res","detail_escarpment.res"]
const BOOKS=[
	"catalogue.gd","village.gd","fieldbook.gd","sidebar.gd","hud.gd","mix.gd",
	"craft.gd","combat.gd","tide.gd","fleet.gd","sight.gd","bodies.gd",
	"missions.gd","muster_flag.gd","globe.gd","forest_pack.gd","fires.gd","archive.gd",
	"rites.gd","climate.gd","omens.gd","stone_menu.gd","mentoring.gd",
	"pointer.gd","sparks.gd","watchfire.gd","tidepools.gd","main.tscn"
]

var next=0
var reader=Thread.new()
var progress_lock=Mutex.new()
var complete=0
var stop_reader=false
var scene_asset
var handoff_started=0
var worst_frame=0
var last_frame=0
var peak=0
var port
var started=0
var waiting={}
var ready_models={}
var unpacked=[]
var cargo_count=0

var stopping=false
var handed_off=false
var match_mark=""

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and !handed_off:
		stopping=true

func drain():
	# Continue pumping the message and render queues until any in-flight
	# asset requests have returned. Never wait on a worker during tree exit.
	for path in waiting.keys():
		var state=ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if state!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:ResourceLoader.load_threaded_get(path)
		waiting.erase(path)

func exit_cover():
	progress_lock.lock()
	stop_reader=true
	progress_lock.unlock()
	while reader.is_alive():
		drain()
		await get_tree().process_frame
	if reader.is_started():reader.wait_to_finish()
	while !waiting.is_empty():
		drain()
		if !waiting.is_empty():await get_tree().process_frame
	print("LANDFALL closed, pending ",waiting.size())
	get_tree().quit()

# A hard SceneTree.quit() (for example the engine's frame limit) bypasses
# the operating system close notification. Pair pending resource requests
# here too. Normal launches and interactive quits have none left.
func _exit_tree():
	if match_mark!="":DirAccess.remove_absolute(match_mark)
	progress_lock.lock()
	stop_reader=true
	progress_lock.unlock()
	if reader.is_started():reader.wait_to_finish()
	for path in waiting.keys():
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	waiting.clear()


func fail(key):
	get_tree().auto_accept_quit=true
	port.failed=true
	port.stage="Could not load "+key.get_file()+". Please check the game files."
	port.queue_redraw()
	push_error(port.stage)

# Launch useful work while the first cover is being composited. All scene
# instantiation, video/server updates and tree edits stay on the main thread.
func read_books(paths:PackedStringArray,probe:bool):
	var shelf=[]
	for path in paths:
		progress_lock.lock()
		var cancel=stop_reader
		progress_lock.unlock()
		if cancel:return null
		var clock=Time.get_ticks_usec()
		var item=ResourceLoader.load("res://"+path)
		var cost=Time.get_ticks_usec()-clock
		if probe:print("BOOT_COST ",path," ",cost)
		if !item:return null
		shelf.append(item)
		progress_lock.lock()
		complete+=1
		peak=maxi(cost,peak)
		progress_lock.unlock()
	return shelf.back()

func queue_cargo():
	for key in CARGO:
		var path="res://"+key
		if ResourceLoader.load_threaded_request(path,"",false)!=OK:
			fail(path)
			return false
		waiting[path]=""
		cargo_count+=1
	return true

func queue_deck():
	while next<DECK.size() and waiting.size()-cargo_count<3:
		var id=DECK[next]
		var path="res://models/"+id+".glb"
		if ResourceLoader.load_threaded_request(path,"PackedScene",false)!=OK:
			fail(path)
			return false
		waiting[path]=id
		next+=1
	return true

# An update without a window: OpenPopulous3D --headless -- --update-now
func quiet_update(finishing:bool,restart:bool):
	handed_off=true
	var updater=load("res://updater.gd").new()
	add_child(updater)
	updater.changed.connect(func():if updater.rate<.0 or updater.state!="working":print("UPDATE ",updater.state,"  ",updater.note))
	var good=true
	if finishing:
		good=await updater.finish()
		if good and restart:updater.restart(["--updated"])
	else:
		await updater.check()
		if updater.state=="found":good=await updater.install()
		else:good=updater.state=="latest"
	get_tree().quit(0 if good else 1)

# The search for the original without a window, changes nothing:
# OpenPopulous3D --headless -- --find-original folder=<a folder to choose>
func quiet_search():
	handed_off=true
	var install=load("res://install.gd").new()
	print("ORIGINAL found: ",install.find_game(null))
	for word in OS.get_cmdline_user_args():
		if word.begins_with("folder="):print("ORIGINAL chosen: ",install.select_folder(word.substr(7),null))
	get_tree().quit()

func check_deck():
	if reader.is_started() and !reader.is_alive():
		scene_asset=reader.wait_to_finish()
		if !(scene_asset is PackedScene):
			fail(SCENE)
			return false
	var model_part=.0
	for key in waiting.keys():
		var progress=[]
		var state=ResourceLoader.load_threaded_get_status(key,progress)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if !progress.is_empty():model_part+=clampf(progress[0],.0,.95)
			continue
		var asset=null
		if state!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:asset=ResourceLoader.load_threaded_get(key)
		var id=waiting[key]
		waiting.erase(key)
		if state!=ResourceLoader.THREAD_LOAD_LOADED or asset==null or (id!="" and !(asset is PackedScene)):
			fail(key)
			return false
		if id=="":
			unpacked.append(asset)
			cargo_count-=1
		else:
			ready_models[id]=asset
	var hull=(ready_models.size()+unpacked.size()+model_part)/(DECK.size()+CARGO.size())
	progress_lock.lock()
	var crew=float(complete)/BOOKS.size()
	progress_lock.unlock()
	port.show_stage(SCENE_LOADING+.072*hull+.148*crew)
	return true

# The updater of a second window leaves the files alone while a match runs.
func mark_match():
	var Updater=load("res://updater.gd")
	var here=Updater.place(OS.get_executable_path(),OS.get_name())
	if here.is_empty() or OS.has_feature("editor"):return
	match_mark=Updater.match_file(here.home)
	Updater.touch(match_mark)
	var beat=Timer.new()
	beat.process_mode=Node.PROCESS_MODE_ALWAYS
	beat.ignore_time_scale=true
	beat.timeout.connect(func():Updater.touch(match_mark))
	add_child(beat)
	beat.start(5.)

func _ready():
	started=Time.get_ticks_msec()
	var opts=OS.get_cmdline_user_args()
	if (opts.has("--smoke-test") or opts.has("--launcher-test")) and DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1280,720))
	var probe=opts.has("--test-run") and opts.has("boot_probe")
	if DisplayServer.get_name()=="headless" and (opts.has("--finish-update") or opts.has("--update-now")):
		await quiet_update(opts.has("--finish-update"),!opts.has("--no-restart"))
		return
	if DisplayServer.get_name()=="headless" and opts.has("--find-original"):
		quiet_search()
		return
	if DisplayServer.get_name()=="headless" and opts.has("--updated"):
		handed_off=true
		var updater=load("res://updater.gd").new()
		add_child(updater)
		await updater.tidy()
		print("UPDATE ",updater.current," runs from its own folder")
		get_tree().quit()
		return
	if DisplayServer.get_name()=="headless" and !probe:
		handed_off=true
		add_child(load(SCENE).instantiate())
		return
	# Set the live window from the full-size mark. The system can
	# otherwise enlarge its 16-pixel ICO entry for high-DPI title bars.
	get_tree().auto_accept_quit=false
	Engine.max_fps=40
	if OS.get_name()=="Windows" and DisplayServer.get_name()!="headless":
		DisplayServer.set_icon(load("res://seamark.png").get_image())
	var plane=CanvasLayer.new()
	plane.layer=69
	add_child(plane)
	if opts.has("--finish-update") or !(opts.has("--smoke-test") or opts.has("--test-run") or opts.has("--play")):
		var page=load("res://launcher.gd").new()
		page.finishing=opts.has("--finish-update")
		plane.add_child(page)
		get_tree().auto_accept_quit=!page.finishing # nobody closes it halfway
		await page.play
		get_tree().auto_accept_quit=false
		page.queue_free()
	port=load("res://harbour.gd").new()
	plane.add_child(port)
	port.show_stage(NATIVE_HANDOFF,"Setting sail")
	port.fill=NATIVE_HANDOFF
	handoff_started=Time.get_ticks_msec()
	if !queue_cargo():return
	if reader.start(read_books.bind(PackedStringArray(BOOKS),probe))!=OK:
		fail(SCENE)
		return
	if !queue_deck():return
	await get_tree().process_frame
	await get_tree().process_frame
	port.show_stage(SCENE_LOADING,"Setting sail")
	last_frame=Time.get_ticks_usec()
	while ready_models.size()<DECK.size() or scene_asset==null or cargo_count>0:
		if stopping:
			await exit_cover()
			return
		if !check_deck() or !queue_deck():return
		if probe and opts.has("early") and next>3:
			notification(NOTIFICATION_WM_CLOSE_REQUEST)
			print("LANDFALL test close ",stopping," pending ",waiting.size())
		await get_tree().process_frame
		var stamp=Time.get_ticks_usec()
		worst_frame=maxi(worst_frame,stamp-last_frame)
		last_frame=stamp
	if stopping:
		await exit_cover()
		return
	unpacked.clear()
	var world_scene=scene_asset
	scene_asset=null
	if !(world_scene is PackedScene):
		fail(SCENE)
		return
	print("LANDFALL script and deck ms ",Time.get_ticks_msec()-handoff_started," peak worker us ",peak," worst pump us ",worst_frame)
	if probe and opts.has("bare"):
	
		print("QA_SUMMARY failures ",int(ready_models.size()!=DECK.size()))
		get_tree().quit()
		return
	handed_off=true
	var field=world_scene.instantiate()

	field.prototypes=ready_models
	field.port=port
	mark_match()
	add_child(field)
	print("LANDFALL model bank ",ready_models.size()," startup ms ",Time.get_ticks_msec()-started)
