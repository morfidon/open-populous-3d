extends RefCounted
# The night of the storm by itself: the first half of the film that opens mission 1
# (open_m01.gd), which is where a player sees it. This name stays for the film
# lists and for the tests.
const Film=preload("res://scenes/open_m01.gd")
const STILLS=[1.7,4.6,7.6,10.5,16.,21.,24.4,28.,31.4,34.9,39.,42.]
static func run(c):
	var o=Film.night(c)
	await Film.storm(c,o)
	# The same place, and nothing on it any more.
	o.sea.power=.4
	c.cam({"p":Film.OUT,"h":.3,"yaw":c.behind(Vector2(-1.,-.3)),"pitch":19,"d":13.,"fov":40},{"yaw":c.behind(Vector2(-1.,.05)),"pitch":13,"d":15.5},6.,"linear")
	c.fade(.0,1.4)
	await c.wait(.6)
	await c.say("o1_7")
	c.title("Seven winters later","",2.9)
	await c.wait(2.6)
