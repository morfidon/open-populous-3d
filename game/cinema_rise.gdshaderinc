// One shared flight for the paper, the flame and the mirrored light on the
// sea. Every lantern is a pure function of its launch time, so a skipped or
// paused scene lands on exactly the same sky. No per frame uploads.
// INSTANCE_CUSTOM  x launch delay, y seed 0..1, z size, w hue 0..1
uniform float age=-1.;
uniform float gain=1.;
uniform float lift=1.;
uniform vec2 breeze=vec2(.34,.09);
uniform float ground_glow=1.;
// The length of the upright axis of an instance is 1 + the metres it climbs
// before the wind may have it: beside a crown it goes straight up. See clear_sky.gd.

vec3 lantern_at(mat4 pose,vec4 row,out float lit,out float t){
	float s=row.y;
	float s2=fract(s*17.31+.37);
	float s3=fract(s*43.77+.11);
	t=age-row.x;
	float fill=smoothstep(-2.2,.4,t);
	float up=max(0.,t);
	float speed=(.46+.34*s2)*lift;
	float climb=speed*(up-1.7*(1.-exp(-up/1.7)));
	float held=length(pose[1].xyz)-1.;
	float open=max(0.,up-(held>.01?held/max(.02,speed)+1.7:0.));
	vec2 slide=breeze*(.62+.76*s3)*(open-2.4*(1.-exp(-open/2.4)));
	float loosen=smoothstep(.4,5.,open);
	slide+=loosen*vec2(.31*sin(up*.41+s*39.),.31*cos(up*.36+s2*41.));
	climb+=loosen*.12*sin(up*.73+s3*30.);
	lit=gain*fill*(1.-smoothstep(27.,44.,climb));
	vec3 up_axis=normalize(pose[1].xyz);
	return pose[3].xyz+up_axis*(climb+.27*row.z)+normalize(pose[0].xyz)*slide.x+normalize(pose[2].xyz)*slide.y;
}
float lantern_heat(vec4 row,float t){
	float f=t*1.3+row.y*61.;
	return .9+.07*sin(f*3.2)+.05*sin(f*5.4+row.y*9.)+.03*sin(f*9.3);
}
