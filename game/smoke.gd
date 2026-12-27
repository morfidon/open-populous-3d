extends Node

# A finished build tests itself: OpenPopulous3D -- --smoke-test [shot=<file.png>]
# It opens the menu over the living globe, looks at the parts that differ from
# system to system, and leaves with 0 when all of them are there.
var g
var wrong=0
func _init(game):g=game

func check(title,ok,more=""):
	if !ok:wrong+=1
	print("SMOKE ","ok    " if ok else "WRONG ",title," ",more)

func _ready():
	var began=Time.get_ticks_msec()
	while (g.booting or g.constructing) and Time.get_ticks_msec()-began<120000:await get_tree().process_frame
	var first=Engine.get_frames_drawn()
	var from=Time.get_ticks_msec()
	while Time.get_ticks_msec()-from<8000:await get_tree().process_frame
	print("SMOKE ",OS.get_name()," ",Engine.get_architecture_name()," ",Engine.get_version_info().string," ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name())
	check("menu is up",g.state=="menu",g.state)
	check("world is built",g.world!=null and g.units.size()>0,str(g.units.size())+" people")
	check("fast army code",ClassDB.class_exists(&"ArmyKernel"))
	var bank=preload("res://safe_slot.gd").new()
	check("save folder",bank.write_enabled and bank.directory.ends_with("/OpenPopulous3D/Saves"))
	var chapter=preload("res://chapter_bank.gd").new()
	check("campaign folder",chapter.write_enabled and chapter.directory.ends_with("/OpenPopulous3D/Campaign"))
	var broken=0
	for name in ResourceLoader.list_directory("res://"):
		if name.get_extension() in ["gd","gdshader"] and load("res://"+name)==null:broken+=1
	check("scripts and shaders load",broken==0,str(broken)+" broken")
	if DisplayServer.get_name()!="headless":
		# Without a graphics chip the processor draws, and one picture can take seconds.
		var least=0 if RenderingServer.get_video_adapter_type()==RenderingDevice.DEVICE_TYPE_CPU else 20
		check("frames",Engine.get_frames_drawn()-first>least,str(Engine.get_frames_drawn()-first)+" in 8 s")
		print("SMOKE note  light in the air: ","on" if preload("res://climate.gd").can_air() else "off, this graphics chip cannot do it")
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		var tones={}
		for y in range(0,img.get_height(),12):
			for x in range(0,img.get_width(),12):tones[img.get_pixel(x,y).to_rgba32()>>12]=true
		check("picture",tones.size()>200,str(tones.size())+" tones")
		for word in OS.get_cmdline_user_args():
			if word.begins_with("shot="):img.save_png(word.substr(5))
	# With the original game on this computer it can also start a real match.
	for word in ["match","mission"]:
		if !OS.get_cmdline_user_args().has(word):continue
		if g.store_id[0]=="":
			print("SMOKE skip  ",word,": the original game was not found")
			continue
		if word=="match":g.begin()
		elif !g.atlas.launch(0):
			check(word+" opens",false,"start it alone, from the menu")
			continue
		from=Time.get_ticks_msec()
		first=0
		while Time.get_ticks_msec()-from<45000:
			await get_tree().process_frame
			if first==0 and g.state=="play" and !g.booting:
				first=Engine.get_frames_drawn()
				from=Time.get_ticks_msec()
		var story=g.cinema!=null and g.cinema.active() # a mission opens with a scene, and the world waits for it
		check(word+" runs",g.state=="play" and (story or g.tick_count>200),"%s%s, step %d, %.0f frames a second"%[g.state,", opening scene" if story else "",g.tick_count,(Engine.get_frames_drawn()-first)/45.])
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			for shot in OS.get_cmdline_user_args():
				if shot.begins_with("shot="):get_viewport().get_texture().get_image().save_png(shot.substr(5).get_basename()+"_"+word+".png")
	print("SMOKE done, wrong ",wrong)
	get_tree().quit(mini(wrong,100))
