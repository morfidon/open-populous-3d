extends RefCounted
# Build 45 gameplay switchboard, the twin of looks.gd. Each rule here adds
# something to play. Turn one off and the match runs as build 44 did.
#   rules.cfg beside the player (or in the user folder):
#     [rules]
#     vigils=false
# Tests may pass rule_off=vigils,slack or rule_only=vigils or rule_off=all.
const ROWS={
	"spies":["Spies","The dye house, borrowed coats, roof fires and rival agents"],
	"boatyard":["Boatyard","Cheaper craft and repairs at a yard on the shore"],
	"company":["Company strip","Counts by kind for a mixed selection"],
	"vigils":["Kneeling stones","Tide Stones, Weather Stones, Needles and Song Houses"],
	"stores":["Stored powers","Gifts from the stones, and Light poured into a seal"],
	"passage":["The passage back","The Navigator's return is staged, and a killer's side gains Light"],
	"slack":["Slack Water","The last duel, learned at a Song House"],
	"cells":["Sea Cells","Prisons on the tide flats, and the ways to open them"],
	"cradle":["Warm beds","People move into lodges, heal there and bring new families"]
}
static var table={}
static var ready=false

static func boot():
	ready=true
	for id in ROWS:table[id]=true
	var cfg=ConfigFile.new()
	for path in ["user://rules.cfg",OS.get_executable_path().get_base_dir().path_join("rules.cfg")]:
		if cfg.load(path)!=OK or !cfg.has_section("rules"):continue
		for id in cfg.get_section_keys("rules"):
			if table.has(id):table[id]=bool(cfg.get_value("rules",id))
	var args=OS.get_cmdline_user_args()
	if !args.has("--test-run"):return
	for v in args:
		if v.begins_with("rule_off="):
			for id in v.substr(9).split(","):
				if id=="all":
					for k in table:table[k]=false
				elif table.has(id):table[id]=false
		elif v.begins_with("rule_only="):
			var keep=v.substr(10).split(",")
			for k in table:table[k]=k in keep

static func on(id:String)->bool:
	if !ready:boot()
	return table.get(id,false)
