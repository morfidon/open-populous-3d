extends ColorRect

# A transparent falloff behind the HUD. No screen read, blur buffer or
# timer of its own. Pausing, restoring a save and the three game speeds
# use the same presentation time as the caster.
const STRENGTH={
	"skyfire":.29, "gale":.25, "earthquake":.32, "firestorm":.35,
	"miasma":.21, "tempest":.33, "tsunami":.36, "caldera":.37
}
const SHADE={
	"skyfire":"100d24", "gale":"091724", "earthquake":"291107", "firestorm":"300d07",
	"miasma":"21112d", "tempest":"100d25", "tsunami":"051b27", "caldera":"320f06"
}
const RECOVERY={
	"skyfire":.72, "gale":1.12, "earthquake":1.24, "firestorm":1.44,
	"miasma":.88, "tempest":1.36, "tsunami":2.65, "caldera":2.45
}
const FADE=.38
var peak=0.
var previous=Color.TRANSPARENT
var ink=Color.TRANSPARENT
var start=0.
var rise=0.
var decay=0.
var broken=false
var cue_color=Color.TRANSPARENT
var combined=false
var bias=Vector2.ZERO

func _init():
	name="SpellVignette"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	material=ShaderMaterial.new()
	material.shader=preload("res://vignette.gdshader")
	reset()

func tilt(direction):
	if direction==bias:return
	bias=direction
	material.set_shader_parameter("pressure_axis",direction)

func reset():
	cue_color=Color.TRANSPARENT
	combined=false
	tilt(Vector2.ZERO)
	visible=false
	color=Color.TRANSPARENT
	peak=.0
	broken=false

func cue(order,restoring=false):
	var id=order.id
	if !STRENGTH.has(id):return
	previous=Color.TRANSPARENT if restoring else (cue_color if combined else color)
	ink=Color(SHADE[id])
	peak=STRENGTH[id]
	start=order.start*.025
	rise=(order.impact-order.start)*.025
	decay=RECOVERY[id]
	broken=false

func cancel(id,tick):
	if peak<=.0 or !STRENGTH.has(id):return
	# Cancel at the last presented intensity. A broken chant never
	# completes its attack and never jumps up to the peak.
	previous=cue_color if combined else color
	if previous.a<=.001:
		reset()
		return
	ink=previous
	broken=true
	start=tick*.025
	rise=.0
	decay=FADE

func sample(now):
	var t=maxf(.0,now-start)
	if broken:return Color(ink,previous.a*(1.-smoothstep(.0,FADE,t)))
	var gain=.0
	if t<rise:
		var u=t/maxf(.001,rise)
		gain=.73*smoothstep(.0,.91,u)+.27*smoothstep(.68,1.,u)
	else:
		gain=1.-smoothstep(.0,decay,t-rise)
	var a=peak*gain
	var join=smoothstep(.0,minf(.24,rise),t)
	if previous.a>.0:
		if t<rise:a=lerpf(previous.a,peak,gain)
		return Color(previous.lerp(ink,join),a)
	return Color(ink,a)

func paint(g):
	if g.state=="pause":return
	if g.state!="play" or g.booting:
		if visible or peak>.0:reset()
		return
	var edge=g.shake.edge_ink if g.shake.strength>.0 else Color.TRANSPARENT
	var when=g.tick_count*.025+clampf(g.step_bank,0.,.025)
	if peak>.0 and when>=start+rise+decay:
		peak=.0
		broken=false
	if peak<=.0 and edge.a<.001:
		if visible or combined or color.a>.0:reset()
		return
	offset_left=g.hud.RAIL_WIDTH-2. if g.hud.visible else .0
	cue_color=sample(when) if peak>.0 else Color.TRANSPARENT
	# A landing leaves a short colour on its own side, even after a long
	# flight. Never add darkness to the crest of the authored spell cue.
	var contact=edge.a*(1.-smoothstep(.0,.28,cue_color.a))
	combined=contact>.0001
	if combined:
		var opacity=cue_color.a+contact*(1.-cue_color.a)
		var weight=contact/opacity
		color=Color(cue_color.lerp(edge,weight),opacity)
		tilt(g.shake.edge_axis.limit_length(1.)*(weight*.208))
	else:
		color=cue_color
		tilt(Vector2.ZERO)
	visible=color.a>=.001
