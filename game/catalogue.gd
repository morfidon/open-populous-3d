extends RefCounted

# Stable IDs are the wire format for saves, orders, cooldowns and AI. The
# decks only choose placement and shortcuts. No gameplay uses a slot.
const CORE=["upwell","undertow","skyfire","bloom","lodge","guardian","firestorm","earthquake","miasma"]
const RITES=["gale","ward","veil","terrace","purify","caldera","echo","tempest","rally","tsunami"]
const TOWN=["hand","slinger","mender","hall","lookout","upgrade","skiff","airship","work","dyehouse","turncoat","boatyard"]
const LAB=["tower","longhouse","shrine","beacon","statue","fence"]
# Deck order is presentation only. CORE and RITES also name the two
# simulation paths used by earlier seeds and regression scenarios.
const POWERS=["upwell","undertow","skyfire","bloom","gale","ward","firestorm","earthquake","miasma"]
const BOONS=["veil","terrace","purify","caldera","echo","tempest","rally","tsunami"]
const BUILD=["lodge","hall","lookout","upgrade","skiff","airship","dyehouse","boatyard"]
const PEOPLE=["guardian","hand","slinger","mender","work","turncoat"]
const VILLAGE=["lodge","guardian"]
# The short match has no builders, boats or timber. With everything unlocked in
# test mode its village page offers all that can stand and fight there.
const VILLAGE_ALL=["lodge","guardian","tower","slinger","longhouse","mender","shrine","beacon"]
static var opened=false
const OMENS=["shove","kinship","hornets","trance","osprey","recall","slack"]
const OMENS_SHORT=["shove","kinship","hornets","trance","osprey","recall"]
# Stable page numbers are used in match saves. Keep the display order
# separate to let the spell tabs sit together above settlement actions.
const DECKS=[POWERS,BOONS,BUILD,PEOPLE,OMENS]
const LABELS=["Powers","Rites","Build","Train","Omens"]
const PREFIX=["","Ctrl + ","Shift + ","Alt + ","Ctrl + Shift + "]
const LONG=[0,1,4,2,3]
const SHORT=[0,1,4,2]
const EARLY_LABELS=["Powers","Rites","Village","","Omens"]
static func order(long_game):
	return LONG if long_game else SHORT
static func advance(page,long_game):
	var tabs=order(long_game)
	return tabs[(tabs.find(page)+1)%tabs.size()]
# Build 45 rows can be switched off in rules.cfg. Read once a session.
const RULED={"dyehouse":"spies","turncoat":"spies","boatyard":"boatyard","slack":"slack"}
static var pages={}
static func allowed(id)->bool:
	return !RULED.has(id) or preload("res://rules.gd").on(RULED[id])
static func shown(page):
	if !pages.has(page):pages[page]=DECKS[page].filter(func(id):return allowed(id))
	return pages[page]
static func items(page,long_game):
	if page not in order(long_game):return []
	if !long_game and page==2:return VILLAGE_ALL if opened else VILLAGE
	if !long_game and page==4:return OMENS_SHORT
	return shown(page) if page in [2,3,4] else DECKS[page]
static func page_count(long_game):
	return order(long_game).size()
static func labels(long_game):
	return LABELS if long_game else EARLY_LABELS
static func slot(id,long_game):
	for page in order(long_game):
		var pos=items(page,long_game).find(id)
		if pos>=0:return Vector2i(page,pos)
	return Vector2i(-1,-1)
# range: how far the caster stands from the aim on level ground, for both sides
# (casting.gd adds a little on a hill). ground: how far from the aim the power
# still moves the land by more than a step, the measure of keepout.gd.
const ACTIONS={
	"campfire":{"title":"Campfire","kind":"post","light":0,"cool":0.,"radius":.4,"tip":"Set a campfire on dry ground. Your group gathers to guard it. Give them a new order to leave."},
	"upwell":{"title":"Upwell","kind":"spell","light":18,"cool":2.,"radius":6.1,"range":22.,"ground":5.3,"tip":"Raise the seabed to link two shores. Aim at a gold ripple for a safe crossing."},
	"undertow":{"title":"Undertow","kind":"spell","light":16,"cool":4.,"radius":4.3,"range":17.,"ground":4.2,"tip":"Flood unprotected ground. Deep water harms both sides."},
	"skyfire":{"title":"Skyfire","kind":"spell","light":30,"cool":8.,"radius":3.3,"range":17.,"relay":true,"tip":"Strike and stun enemies or silence a lookout. Aim at its roof."},
	"bloom":{"title":"Bloom","kind":"spell","light":20,"cool":7.,"radius":4.2,"range":22.,"tip":"Restore up to 58 health to nearby allies."},
	"lodge":{"title":"Lodge","kind":"build","light":36,"wood":14,"cool":3.,"radius":1.3,"duration":36.,"tip":"Build near the hearth. A new lodge adds four beds.","quick":"Build near home. Carpenters walk to the site. The lodge adds four beds and speeds up free recruits."},
	"guardian":{"title":"Guardian","kind":"train","light":13,"wood":3,"cool":0.,"radius":0.,"duration":12.,"tip":"Guards the front line in close combat. Keep archers behind them.","quick":"Defends the gate with a bow. Training reserves one bed."},
	"firestorm":{"title":"Firestorm","kind":"spell","light":44,"cool":28.,"radius":4.8,"range":17.,"relay":true,"tip":"Rain burning stones on enemies for four seconds."},
	"earthquake":{"title":"Earthquake","kind":"spell","light":32,"cool":21.,"radius":5.4,"range":17.,"ground":4.7,"tip":"Split dry ground and stun enemies along the molten fault."},
	"miasma":{"title":"Miasma","kind":"spell","light":24,"cool":17.,"radius":4.,"range":17.,"relay":true,"tip":"Poison and slow enemies inside a cloud for eight seconds."},
	"gale":{"title":"Gale","kind":"spell","light":22,"cool":12.,"radius":4.6,"range":17.,"tip":"A whirlwind hurls nearby enemies after a short warning. Ward blocks the gust. Walls and cliffs limit how far foes fly."},
	"ward":{"title":"Ward","kind":"spell","light":26,"cool":19.,"radius":4.5,"range":22.,"tip":"For 12 seconds, allies inside take half damage and resist wind. Water is still deadly."},
	"veil":{"title":"Veil","kind":"spell","light":19,"cool":16.,"radius":4.8,"range":22.,"tip":"Hide your people in mist for 11 seconds. Attacking or approaching a foe gives them away."},
	"terrace":{"title":"Terrace","kind":"spell","light":15,"cool":6.,"radius":4.,"range":22.,"ground":3.6,"tip":"Level a patch of dry, uneven land for building. Shorelines and foundations stay intact."},
	"purify":{"title":"Purify","kind":"spell","light":14,"cool":9.,"radius":5.,"range":22.,"tip":"Clear nearby poison and stuns, then protect your group from poison for eight seconds."},
	"caldera":{"title":"Caldera","kind":"spell","light":65,"cool":48.,"radius":5.2,"range":17.,"ground":5.2,"tip":"A warning tremor precedes a volcanic cone. Three pulses burn enemies. Escape the rim."},
	"echo":{"title":"Echo","kind":"spell","light":17,"cool":17.,"radius":1.,"range":22.,"tip":"Create a lure for 14 seconds. It draws nearby fire but cannot fight or claim land."},
	"tempest":{"title":"Tempest","kind":"spell","light":39,"cool":27.,"radius":3.8,"range":17.,"tip":"Send a storm past the target. It strikes six times along the casting line."},
	"rally":{"title":"Rally","kind":"spell","light":25,"cool":22.,"radius":5.2,"range":22.,"tip":"Allies in the ring at the call move and attack faster for 13 seconds."},
	"tsunami":{"title":"Tsunami","kind":"spell","light":50,"cool":36.,"radius":5.3,"range":17.,"tip":"Send a wave inland from an open shore. It hits both armies, damages buildings and puts out fires. A direct hit sinks a skiff. High ground breaks the wave."},
	"shove":{"title":"Surge","kind":"spell","light":7,"cool":3.,"radius":1.65,"range":17.,"tip":"Throw nearby foes away from the blast. Aim just behind them to push them toward you."},
	"kinship":{"title":"Kinship","kind":"spell","light":14,"cool":10.,"radius":3.25,"range":22.,"tip":"Recruit distant settlers as builders. Each needs a spare bed. Walking up to them recruits for free.","quick":"Recruit distant settlers as guardians. Each needs a spare bed. Walking up to them recruits for free."},
	"hornets":{"title":"Hornets","kind":"spell","light":23,"cool":17.,"radius":3.8,"range":17.,"tip":"Send a swarm to scatter your enemies and force balloons down."},
	"trance":{"title":"Trance","kind":"spell","light":37,"cool":26.,"radius":3.1,"range":17.,"tip":"Turn up to two enemy fighters to your side for 18 seconds."},
	"osprey":{"title":"Osprey","kind":"spell","light":62,"cool":51.,"radius":6.4,"range":17.,"tip":"Mark an enemy on foot. The bird dives six times for 32 damage. Every second time it carries its catch up into the sky and lets go."},
	"recall":{"title":"Homeward","kind":"spell","light":32,"cool":24.,"radius":4.2,"range":22.,"tip":"Bring allies in the ring back to your hearth. Pull a group out of danger or reinforce home."},
	"slack":{"title":"Slack Water","kind":"spell","light":110,"cool":0.,"radius":3.,"range":22.,"tip":"Stop the sea between two tides. Every fighter on both sides is brought to the same ground, and the last side standing wins the match. Once in a match."},
	"hand":{"title":"Builder","kind":"train","light":9,"wood":0,"cool":0.,"duration":10.,"radius":0.,"tip":"Gathers timber, builds and repairs. You can hire a first builder even when beds are full."},
	"slinger":{"title":"Archer","kind":"train","light":17,"wood":5,"cool":0.,"duration":16.,"radius":0.,"hall":true,"tip":"Fires arrows from a distance. Right-click a friendly lookout to post one archer."},
	"mender":{"title":"Priest","kind":"train","light":21,"wood":6,"cool":0.,"duration":20.,"radius":0.,"hall":true,"tip":"Heals your people. When the wounded are safe, a priest can persuade a nearby enemy to join you."},
	"hall":{"title":"Hall","kind":"build","light":32,"wood":22,"cool":4.,"duration":42.,"radius":1.5,"tip":"Build near the hearth to unlock archers, priests and balloons."},
	"lookout":{"title":"Lookout","kind":"build","light":24,"wood":15,"cool":6.,"duration":32.,"radius":.69,"tip":"Build up to four home lookouts or one smaller outpost by each gate you hold. Select an archer and right-click to post a sentry."},
	"upgrade":{"title":"Expand","kind":"upgrade","light":23,"wood":12,"cool":4.,"duration":27.,"radius":1.3,"tip":"Click your finished lodge to add four beds and reinforce its walls. Each lodge can expand once."},
	"skiff":{"title":"Skiff","kind":"boat","light":18,"wood":10,"cool":9.,"radius":1.25,"tip":"Launch on open water by a friendly shore. Carries five. Select people and right-click the sail."},
	"airship":{"title":"Balloon","kind":"boat","light":38,"wood":18,"cool":22.,"radius":1.1,"hall":true,"tip":"Launch on clear land by the hearth. Select up to two people and right-click this balloon to board. They stay aboard until you press U. Archers shoot from the basket and reach half as far again."},
	"work":{"title":"Work crews","kind":"order","light":0,"cool":0.,"radius":0.,"tip":"Reset the selected builders to automatic work. With none selected, reset all builders on land."},
	"dyehouse":{"title":"Dye house","kind":"build","light":26,"wood":14,"cool":4.,"duration":34.,"radius":1.2,"hall":true,"tip":"Build near the hearth to train spies. Its dyers can match any colour, even theirs."},
	"boatyard":{"title":"Boatyard","kind":"build","light":22,"wood":16,"cool":4.,"duration":30.,"radius":1.2,"tip":"Build on the shore near home. Skiffs and balloons cost much less light, and craft moored beside the yard are repaired."},
	"turncoat":{"title":"Spy","kind":"train","light":19,"wood":4,"cool":0.,"duration":16.,"radius":0.,"dye":true,"tip":"Left alone for two seconds, a spy puts on rival colours. Right-click a rival roof to set it on fire, or a lookout to silence it. Navigators, lookouts, patrols and other spies see through the coat."},
	"tower":{"title":"Tower","kind":"lab","light":0,"cool":0.,"radius":.62,"model":"lantern","scale":2.18,"tip":"Shoots at rivals that come close. Build it on level ground. Up to four can stand at once."},
	"longhouse":{"title":"Hall","kind":"lab","light":0,"cool":0.,"radius":1.48,"model":"longhouse","scale":1.45,"tip":"A large hall for your village. It adds no beds. In this match, archers and priests train without one."},
	"shrine":{"title":"Shrine","kind":"lab","light":0,"cool":0.,"radius":1.08,"model":"sanctum","scale":2.4,"tip":"A stone temple with two spires. It decorates your village and stands more damage than a lodge."},
	"beacon":{"title":"Beacon","kind":"lab","light":0,"cool":0.,"radius":.56,"model":"beacon","scale":1.91,"tip":"A tall post with your banners. It marks a place on the island but does not shoot or claim land."},
	"statue":{"title":"Statue","kind":"lab","light":0,"cool":0.,"radius":1.1,"model":"oracle","scale":1.67},
	"fence":{"title":"Fence","kind":"lab","light":0,"cool":0.,"radius":.42,"model":"stockade","scale":.43}
}
# Timers every build 44 save carries. Newer actions start at zero when an
# older match is opened, so the list of a save must never grow past this.
const BASE44=["upwell","undertow","skyfire","bloom","lodge","guardian","firestorm","earthquake","miasma",
	"gale","ward","veil","terrace","purify","caldera","echo","tempest","rally","tsunami",
	"shove","kinship","hornets","trance","osprey","recall",
	"hand","slinger","mender","hall","lookout","upgrade","skiff","airship","work",
	"tower","longhouse","shrine","beacon","statue","fence"]
static func fresh():
	var timers={}
	for id in ACTIONS:
		if id!="campfire":timers[id]=0.
	return timers
static func shortcut(id,long_game=false):
	if id in LAB:return "F"+str(4+LAB.find(id))
	var key=slot(id,long_game)
	return PREFIX[key.x]+str(key.y+1) if key.x>=0 else ""
