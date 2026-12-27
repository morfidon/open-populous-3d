// x is the continuous simulation clock, y rain/snow and zw the trade wind.
// A moving Gale is in world space, avoiding discontinuities at the date line.
global uniform vec4 forest_weather;
global uniform vec4 forest_gale;
// Root in mesh space, inverse height, flexibility and inverse crown radius.
uniform vec4 crown_shape=vec4(-.808449,.623584,.72,1.06474);


// Use the same observer for shadow cascades and color passes. Detail fades
// through the projected height of each plant, independent of mesh LOD.
void sway_crown(inout vec3 v,inout vec3 n,mat4 model,vec3 eye,bool falling){
	float h=max(.0,v.y-crown_shape.x);
	float t=clamp(h*crown_shape.y,.0,1.);
	vec3 centre=model[3].xyz;
	vec3 away=(centre-eye)*crown_shape.y;
	float dist2=dot(away,away);
	float size2=dot(model[1].xyz,model[1].xyz);
	float storm=forest_weather.y;
	// Distant ferns become subpixel before palms. Storm fronts keep their
	// broad movement much farther out than the small fair-weather sway.
	float end2=mix(6400.,36100.,max(storm,forest_gale.w))*size2;
	if(dist2>=end2||t<.0001||dot(forest_weather.zw,forest_weather.zw)<.001)return;
	float fade=1.-smoothstep(.31*end2,end2,dist2);
	float detail_wind=1.-smoothstep(1024.*size2,5184.*size2,dist2);
	float clock0=forest_weather.x;
	float seed=dot(centre,vec3(3.76,-1.27,5.83));
	float swath=dot(centre,vec3(.418,-.194,.266));
	float pulse=sin(1.71*clock0-swath-.41*t);
	float slow=sin(.81*clock0+seed*.275+.315*swath);
	float beat=.0;
	if(detail_wind>.0)beat=sin(3.41*clock0+seed+.97*pulse)*detail_wind;
	vec2 wind=forest_weather.zw;
	vec2 gust=wind*(.69+.22*pulse+.18*slow+.13*beat);
	gust+=vec2(-wind.y,wind.x)*(.145*slow+.103*beat);
	gust*=.033+.298*storm;
	float whirl=.0;
	vec2 bend;
	if(falling||forest_gale.w>.001){
		vec3 radial=normalize(centre);
		vec3 east=normalize(vec3(radial.z,.0,-radial.x)+vec3(.00001));
		vec3 south=cross(east,radial);
		float inv_size=inversesqrt(max(1.e-12,size2));
		if(falling)fade*=smoothstep(.19,.89,dot(radial,model[1].xyz)*inv_size);
		if(forest_gale.w>.001){
			vec3 rel=radial*tide_radius-forest_gale.xyz;
			float rr=dot(rel,rel);
			whirl=forest_gale.w*(1.-smoothstep(1.21,44.,rr));
			vec2 chart=vec2(dot(rel,east),dot(rel,south))*inversesqrt(max(.18,rr));
			gust+=(vec2(-chart.y,chart.x)-.14*chart)*whirl*(.59+.106*beat);
		}
		vec3 motion=east*gust.x+south*gust.y;
		bend=vec2(dot(model[0].xyz,motion),dot(model[2].xyz,motion))*inv_size;
	}else{
		// In the globe frame the south tangent is the projection of
		// world down into local xz. Its perpendicular is local east.
		vec2 east=normalize(vec2(-model[2].y,model[0].y)+vec2(1.e-10));
		bend=east*gust.x+vec2(-east.y,east.x)*gust.y;
	}
	// Keep curvature as a vector. Integrating a circular arc directly in
	// this basis avoids normalization, square roots and a zero-angle seam.
	vec2 arc=bend*(t*crown_shape.z*fade);
	float a2=dot(arc,arc);
	if(a2>.6724){
		arc*=.82*inversesqrt(a2);
		a2=.6724;
	}
	float sinc=1.+a2*(-.16666667+.00833333*a2);
	float vers=.5+a2*(-.04166667+.00138889*a2);
	vec2 branch=v.xz;
	float reach=dot(branch,arc);
	float along=dot(n.xz,arc);
	v.xz+=arc*(vers*(h-reach));
	v.y+=h*(sinc-1.)-sinc*reach;
	n.xz+=arc*(sinc*n.y-vers*along);
	n.y+=-sinc*along-a2*vers*n.y;
	if(detail_wind>.0){
		vec2 relative=branch*crown_shape.w;
		float tip=smoothstep(.06,.68,dot(relative,relative))*smoothstep(.17,.61,t);
		float flap=sin(5.14*clock0+seed+dot(relative,vec2(4.21,-3.18))-.69*beat);
		float flutter=tip*detail_wind*fade*(.005+.041*storm+.066*whirl)*flap;
		v.xz+=relative*flutter*.36;
		v.y+=flutter;
	}
}
