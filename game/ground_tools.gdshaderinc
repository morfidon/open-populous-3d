// Build 45 world looks. Each switch is one row in looks.gd; all off is build 44.
uniform bool look_ground=false;
uniform bool look_shore=false;
uniform bool look_rock=false;
uniform bool look_snow=false;
float bed_hash(float n){return fract(sin(n*12.9898+4.1)*43758.5453);}
// Three grounds compete by height: the tallest one shows, with a ragged seam.
vec3 rival_blend(vec3 rise,vec3 share){
	vec3 top=rise*.62+share;
	top*=step(.004,share);
	float crest=max(top.x,max(top.y,top.z))-.17;
	vec3 w=max(top-crest,vec3(0.));
	return w/max(.0001,w.x+w.y+w.z);
}
