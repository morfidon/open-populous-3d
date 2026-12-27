extends RefCounted
# Build one of several looks out of a shared shader. The source file keeps the
# build 44 text; new passages sit behind #ifdef and exist only when asked for.
static var made={}
# Test runs only (look_rounds): [file name, old text, new text], so one start can
# compare several versions of a passage. Always empty in play.
static var patches=[]
static func pick(path:String,flags:Array)->Shader:
	var base:Shader=load(path)
	if flags.is_empty():return base
	var key=path+"|"+",".join(PackedStringArray(flags))+("" if patches.is_empty() else str(hash(patches)))
	if made.has(key):return made[key]
	var text=base.code
	for part in patches:
		var line="#include \"res://"+part[0]+"\""
		if line in text:text=text.replace(line,load("res://"+part[0]).code)
		if path.ends_with("/"+part[0]) or part[0].ends_with("inc"):
			if part[1] in text:text=text.replace(part[1],part[2])
			elif path.ends_with("/"+part[0]) or line in base.code:print("PATCH MISSED ",part)
	# Definitions go directly behind the shader_type line.
	var cut=text.find("shader_type")
	cut=text.find(";",cut)+1
	var head=""
	for id in flags:head+="\n#define "+str(id)
	var shader=Shader.new()
	shader.code=text.substr(0,cut)+head+"\n"+text.substr(cut)
	made[key]=shader
	return shader
