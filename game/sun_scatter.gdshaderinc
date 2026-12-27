// Physical height in world metres. Project the height gradient onto the
// tangent plane in view space, including on meshes with no usable UV frame.
global uniform vec4 sun_color;
vec3 surface_relief(vec3 n,vec3 p,float height_m) {
	vec3 dp=dFdx(p),dq=dFdy(p);
	vec3 px=cross(dq,n),py=cross(n,dp);
	float area=dot(dp,px);
	vec3 dh=(px*dFdx(height_m)+py*dFdy(height_m))*sign(area);
	dh/=max(.0000001,abs(area));
	// Clamp the change on seams and degenerate triangles at a silhouette.
	return normalize(n-dh*inversesqrt(1.+6.75*dot(dh,dh)));
}
vec3 sun_wrap(vec3 n,vec3 v,vec3 diffuse,vec4 key,float fibre,float gain) {
	float grazing=1.-clamp(dot(n,v),0.,1.);
	float back=clamp(-dot(v,key.xyz),0.,1.);
	float turn=max(0.,dot(n,key.xyz)+key.w);
	float sheen=grazing*grazing*(.68+.32*grazing);
	float edge=sheen*turn*(.47+.63*back);
	vec3 glow=sun_color.rgb*(.77+.42*sqrt(max(diffuse,vec3(.0))));
	// Thin leaves and woven sails transmit a little warm light through
	// the material even when their front face is turned away from the sun.
	vec3 tint=sqrt(max(diffuse,vec3(.0)))*vec3(1.35,1.08,.54);
	return gain*(glow*edge+tint*sun_color.rgb*fibre*back*back*(.24+.33*grazing));
}
