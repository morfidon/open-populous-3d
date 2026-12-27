extends RefCounted

# A replay stores the zero-based variant. The simulation owns the release tick.
const FILES={
	"shove":["say_chantshove1m","say_chantshove2ma","say_chantshove3m"],
	"kinship":["say_chantkinship1ma","say_chantkinship2m","say_chantkinship3m"],
	"hornets":["say_chanthornets1m","say_chanthornets2ma","say_chanthornets3m"],
	"trance":["say_chanttrance1m","say_chanttrance2m","say_chanttrance3ma"],
	"osprey":["say_chantosprey1ma","say_chantosprey2m","say_chantosprey3m"],
	"recall":["say_chantrecall1m","say_chantrecall2m","say_chantrecall3m"],
	"upwell":["say_chantupwell1ma","say_chantupwell2m","say_chantupwell3m"],
	"undertow":["say_chantundertow1ma","say_chantundertow2m","say_chantundertow3m"],
	"skyfire":["say_chantskyfire1m","say_chantskyfire2m","say_chantskyfire3m"],
	"bloom":["say_chantbloom1m","say_chantbloom2m","say_chantbloom3m"],
	"firestorm":["say_chantfirestorm1m","say_chantfirestorm2m","say_chantfirestorm3m"],
	"earthquake":["say_chantearthquake1m","say_chantearthquake2m","say_chantearthquake3m"],
	"miasma":["say_chantmiasma1m","say_chantmiasma2ma","say_chantmiasma3ma"],
	"gale":["say_chantgale1ma","say_chantgale2m","say_chantgale3m"],
	"ward":["say_chantward1m","say_chantward2m","say_chantward3m"],
	"veil":["say_chantveil1m","say_chantveil2m","say_chantveil3m"],
	"terrace":["say_chantterrace1m","say_chantterrace2m","say_chantterrace3m"],
	"purify":["say_chantpurify1m","say_chantpurify2m","say_chantpurify3ma"],
	"caldera":["say_chantcaldera1m","say_chantcaldera2m","say_chantcaldera3m"],
	"echo":["say_chantecho1m","say_chantecho2m","say_chantecho3m"],
	"tempest":["say_chanttempest1m","say_chanttempest2m","say_chanttempest3m"],
	"rally":["say_chantrally1m","say_chantrally2m","say_chantrally3ma"],
	"tsunami":["say_chanttsunami1mb","say_chanttsunami2m","say_chanttsunami3mc"],
	"slack":["say_chantslack1m","say_chantslack2m","say_chantslack3m"]
}
const TICKS={
	"shove":[38,45,24],
	"kinship":[25,39,25],
	"hornets":[30,29,39],
	"trance":[34,39,45],
	"osprey":[32,42,41],
	"recall":[27,50,40],
	"upwell":[36,39,40],
	"undertow":[31,36,33],
	"skyfire":[14,32,25],
	"bloom":[20,22,35],
	"firestorm":[51,40,43],
	"earthquake":[31,34,34],
	"miasma":[43,40,34],
	"gale":[21,28,37],
	"ward":[26,34,46],
	"veil":[37,20,48],
	"terrace":[24,37,25],
	"purify":[24,28,34],
	"caldera":[30,26,36],
	"echo":[33,33,40],
	"tempest":[30,18,31],
	"rally":[34,43,27],
	"tsunami":[30,50,49],
	"slack":[116,162,124]
}
# End of sustained speech, excluding the room tail. A held lesson can
# resume without waiting for the whole Ogg to run out.
const VOICED_END={
	"shove":[1325,1565,1280],
	"kinship":[1035,1535,955],
	"hornets":[1185,1645,1405],
	"trance":[1335,1285,2170],
	"osprey":[1620,1565,1770],
	"recall":[1350,1650,1365],
	"upwell":[1465,1610,1395],
	"undertow":[1890,1990,1290],
	"skyfire":[820,1605,1260],
	"bloom":[1410,1150,1850],
	"firestorm":[1930,1610,1605],
	"earthquake":[1290,1700,1660],
	"miasma":[1770,2385,1350],
	"gale":[1420,1665,1775],
	"ward":[1310,1990,1555],
	"veil":[1635,1110,1805],
	"terrace":[1375,1325,950],
	"purify":[1815,935,1270],
	"caldera":[1930,2060,1895],
	"echo":[1365,1665,1595],
	"tempest":[1330,2085,2080],
	"rally":[1805,1770,1190],
	"tsunami":[1250,2305,1675],
	"slack":[3420,4700,3715]
}

static func ticks(id,variant)->int:
	if !TICKS.has(id) or variant<0 or variant>=TICKS[id].size():return 0
	return TICKS[id][variant]

static func clip(id,variant)->String:
	if !FILES.has(id) or variant<0 or variant>=FILES[id].size():return ""
	return FILES[id][variant]
