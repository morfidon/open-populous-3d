// Only the short-lived batches of toppled trees use this bend. Preserve the
// source topology and UVs. Widen the fold on limbs far from the main stem.
instance uniform bool fallen_tree=false;
uniform sampler2D fallen_surface:filter_linear,repeat_enable;
void fallen_bend(inout vec3 v, inout vec3 n, vec4 data, mat4 pose){
	float contact=data.y*smoothstep(-.86,-.41,v.y);
	float lift=v.y-data.w;
	float radius=length(v.xz)*.794;
	if(lift>-.11-radius && abs(data.z)>.00001){
		float theta=data.z*smoothstep(-.11-radius,.16+radius,lift);
		vec3 axis=vec3(cos(data.x),0.,sin(data.x));
		float s=sin(theta), c=cos(theta);
		vec3 hinge=vec3(0.,data.w,0.);
		vec3 r=v-hinge;
		v=hinge+r*c+cross(axis,r)*s+axis*dot(axis,r)*(1.-c);
		n=n*c+cross(axis,n)*s+axis*dot(axis,n)*(1.-c);
	}
	if(contact<.001)return;
	// One support plane per trunk. All five reads use the same positions
	// across a batch instance. Per-blade height projection shears connected
	// triangles on cliff faces and across the waterline.
	vec3 up=normalize(pose[3].xyz+pose[1].xyz*.044);
	vec3 right=normalize(vec3(up.z,0.,-up.x));
	vec3 south=cross(right,up);
	vec2 uv=vec2(atan(up.x,up.z)/TAU,-asin(clamp(up.y,-1.,1.))/PI)*(tide_radius/40.743665)+.5+.5/vec2(512.,256.);
	vec2 stride=vec2(.395/256./max(.045,length(up.xz)),.395/128.);
	vec2 x=vec2(stride.x,0.);
	vec2 z=vec2(0.,stride.y);
	float h=textureLod(fallen_surface,uv,0.).r;
	float dx=textureLod(fallen_surface,uv+x,0.).r-textureLod(fallen_surface,uv-x,0.).r;
	float dz=textureLod(fallen_surface,uv+z,0.).r-textureLod(fallen_surface,uv-z,0.).r;
	vec3 normal=normalize(.79*up-dx*right-dz*south);
	vec3 local_up=normalize(normal*mat3(pose));
	float size0=max(.13,length(pose[1].xyz));
	float gap=dot(local_up,v)+dot(normal,pose[3].xyz-up*(tide_radius+h))/size0;
	float d=max(.0,.067-gap);
	if(d>.00001){
		v+=local_up*(contact*min(.789,d*d/(d+.147)));
		// Inverse-transpose of the softness along the contact normal.
		float residual=.147/(d+.147);
		float squash=max(.47,1.-contact*(1.-residual*residual));
		n=normalize(n+local_up*dot(n,local_up)*(1./squash-1.));
	}
}
