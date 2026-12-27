extends RefCounted

# The broad panels remain readable at high zoom. At ground level these
# are the broken joints released between them. The generator is called
# once per collapse; no mesh construction or RNG on visual frames.
static func dress(d,k):
	if k in ["watch","tower","lantern","lookout","beacon"]:gallery(d,k=="beacon")
	elif k in ["stockade","frame","fence"]:palisade(d,k=="frame")
	elif k in ["spire","stone","shrine","totem","statue","gate","gatehouse","mooring","tidestone"]:masonry(d,k,true)
	else:eaves(d,k in ["hall","hearth","longhouse"])

static func eaves(d,hall):
	var count=10 if hall else 8
	var width=.94 if hall else .837
	var depth=.482 if hall else .661
	var height=.94 if hall else 1.06
	# Stagger which side is lost first without changing the model axes.
	var start=d.rng.randi_range(0,count-1)
	var pitch=-.901 if hall else -.714
	for j in count:
		if d.allowance<=0:return
		var i=(start+j)%count
		var a=TAU*(i+.33)/count
		var side=Basis(Vector3.UP,atan2(depth*sin(a),width*cos(a)))
		var edge=Vector3(sin(a)*width,.0,cos(a)*depth)
		var drift=d.rng.randf_range(-.041,.039)
		var y=.493 if hall else .559
		var beam=side*Basis(Vector3.RIGHT,pitch+drift)
		var height0=height*(.84+.052*sin(4.22*i))
		var tipped=beam*Basis(Vector3.BACK,drift*2.)
		d.part("rib",edge*.62+Vector3.UP*(height0-.058),Vector3(.049,.737+drift,.043),tipped,1.14)
		d.part("shingle",edge*.954+Vector3.UP*(y+drift),Vector3(.176+drift,.34,.087),tipped,1.76,.592)
		d.part("plate",edge*.72+Vector3.UP*(.19+drift),Vector3(.161,.166+drift,.126),side,.68)
		d.part("log",edge*.789+Vector3.UP*(y-.084),Vector3(.074,.332+drift,.079),side*Basis(Vector3.BACK,1.55+drift),.946)
		if i%2==0:
			d.part("panel",edge*.766+Vector3.UP*.343,Vector3(.185,.273,.114),side*Basis(Vector3.BACK,.092),1.04)
		else:
			d.part("shingle",edge*.309+Vector3.UP*(height0+.217),Vector3(.213,.361,.107),tipped,1.38,.592)
	# Opposing door stiles and a lintel above the front steps.
	for s in [-1.,1.]:
		d.part("rib",Vector3(.161*s,.269,depth*.894),Vector3(.076,.498,.063),Basis(Vector3.RIGHT,.025),.72)
		d.part("rib",Vector3(.075*s,.287,depth*.848),Vector3(.126,.339,.041),Basis(Vector3.BACK,.08*s),.898)
	d.part("arch",Vector3(.0,.534,depth*.872),Vector3(.49,.149,.111),Basis.IDENTITY,.93,.143)
	if hall:
		for i in 3:
			d.part("log",Vector3((i-1)*.52,.965,.0),Vector3(.061,.556,.071),Basis(Vector3.BACK,1.527),1.15)

static func gallery(d,beacon):
	var s=(1.68 if beacon else 2.18)/d.scale0
	var count=8 if beacon else 10
	for i in count:
		if d.allowance<=0:return
		var yaw=Basis(Vector3.UP,i*TAU/count)
		var j=d.rng.randf_range(-.039,.042)
		var bow=yaw*Basis(Vector3.RIGHT,-.897+j)
		d.part("rib",yaw*Vector3(.0,1.197,.285)*s,Vector3(.029,.491+j,.028)*s,yaw*Basis(Vector3.BACK,.46 if i%2 else -.46),1.24)
		d.part("arch",yaw*Vector3(.0,1.417,.315)*s,Vector3(.214,.073,.043)*s,yaw*Basis(Vector3.RIGHT,.81),1.092,.126)
		d.part("shingle",yaw*Vector3(.0,1.546+j,.334)*s,Vector3(.162,.301,.056)*s,bow,1.638,.592)
		d.part("plate",yaw*Vector3(.0,.101+j,.207)*s,Vector3(.156,.114,.163)*s,yaw,.73)
		if i%2==0:
			d.part("rib",yaw*Vector3(.0,.96,.251)*s,Vector3(.043,.319,.032)*s,yaw*Basis(Vector3.BACK,1.43+j),.997)
	# Small bronze cap above the rope crown.
	d.part("arch",Vector3(.0,1.813,.0)*s,Vector3(.159,.113,.092)*s,Basis.IDENTITY,1.373,.443)

static func palisade(d,building):
	for i in 8:
		if d.allowance<=0:return
		var yaw=Basis(Vector3.UP,i*PI*.25) if building else Basis.IDENTITY
		var x=d.rng.randf_range(-.014,.016)
		var offset=yaw*Vector3(x,.0,.641) if building else Vector3(.218*(i-3.5),.0,x)
		d.part("rib",offset+Vector3.UP*(.916+x),Vector3(.088,.337,.09),yaw*Basis(Vector3.BACK,x),1.446)
		d.part("rib",offset+Vector3.UP*(.518+x),Vector3(.045,.242,.048),yaw*Basis(Vector3.BACK,1.47+x),1.03)
		if building:
			d.part("log",offset*.91+Vector3.UP*.081,Vector3(.079,.417,.087),yaw*Basis(Vector3.BACK,1.56),.836)
		else:
			d.part("log",offset+Vector3.UP*.075,Vector3(.12,.139,.118),yaw,.536)

# Preserve the opening through the middle of the carved gates. The rim
# splits into curved voussoirs, with bronze pins and the stair courses
# coming free separately. The little tide marker has no thatched roof.
static func masonry(d,kind,detail):
	var narrow=kind in ["spire","statue","totem","tidestone"]
	var humble=kind=="mooring"
	var radius=.239 if narrow else .651 if humble else .778
	if !detail:
		for i in 6:
			var yaw=Basis(Vector3.UP,i*TAU/6.)
			var offset=yaw*Vector3(.0,.112,radius*.612)
			d.part("plate",offset,Vector3(.181 if narrow else .5,.213,.178 if narrow else .373),yaw,.622,.302)
		if narrow:
			for i in 5:
				var yaw=Basis(Vector3.UP,i*.233)
				d.part("plate",Vector3(.0,.283+i*.166,.0),Vector3(.255-.016*i,.219,.189),yaw,.746+i*.104,.302)
			d.part("arch",Vector3(.0,1.049,.0),Vector3(.362,.126,.21),Basis.IDENTITY,1.1,.443)
		elif humble:
			for i in 6:
				var yaw=Basis(Vector3.UP,TAU*i/6.)
				d.part("panel",yaw*Vector3(.0,.471,.399),Vector3(.38,.624,.235),yaw,.847,.302)
			d.part("arch",Vector3(.0,.994,.0),Vector3(.765,.29,.221),Basis.IDENTITY,.92,.443)
		else:
			for i in 9:
				var a=(i-4.)*.52
				var turn=Basis(Vector3.BACK,a)
				d.part("arch",Vector3(.0,.829,-.273)+turn.y*.429,Vector3(.256,.24,.191),turn,1.167,.302)
			for s in [-1.,1.]:
				d.part("plate",Vector3(s*.298,.43,-.271),Vector3(.239,.482,.26),Basis.IDENTITY,.714,.302)
		return
	for i in 10:
		if d.allowance<=0:return
		var yaw=Basis(Vector3.UP,i*.62832)
		var shift=d.rng.randf_range(-.045,.047)
		var at=yaw*Vector3(.0,.155+shift,radius*.883)
		d.part("plate",at,Vector3(.17+shift,.131,.149),yaw,.61,.302)
		d.part("arch",at*.82+Vector3.UP*.145,Vector3(.182,.076,.08),yaw,1.176,.443 if i%4==0 else .302)
		if narrow or humble:
			d.part("plate",yaw*Vector3(.0,.393+.054*i,radius*.446),Vector3(.074,.13,.109),yaw,1.29,.302)
		else:
			var turn=Basis(Vector3.BACK,(i-4.5)*.49)
			d.part("arch",Vector3(.0,.826,-.192)+turn.y*.449,Vector3(.173,.15,.076),turn,1.21,.443 if i%3==0 else .302)
	if !narrow:
		for i in 4:
			d.part("plate",Vector3(.0,.276-.035*i,.289+.109*i),Vector3(.468,.114,.12),Basis.IDENTITY,.521,.302)
