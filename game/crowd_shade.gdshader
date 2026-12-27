shader_type spatial;
// Shadow casters of the crowd: position only.
render_mode unshaded,cull_disabled,shadows_disabled;
const int CROWD_EXTRA=90;
#include "res://crowd_pose.gdshaderinc"
void vertex(){
	mat4 model;
	float who;
	crowd_apply(INSTANCE_CUSTOM.x,CUSTOM0,CUSTOM1,CUSTOM2,VERTEX,NORMAL,model,who);
	VERTEX=(model*vec4(VERTEX,1.)).xyz;
	NORMAL=normalize(mat3(model)*NORMAL);
}
void fragment(){ALBEDO=vec3(0.);}
