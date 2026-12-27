extends CompositorEffect

# One pixel without a number in it (a lamp that touches a surface can make one)
# is nothing by itself. The lens blur spreads it into a black hexagon in a
# white ball. So before the lens looks, such a pixel takes its neighbour's
# colour, and nothing is brighter than the lens can carry.
const CODE="""#version 450
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(rgba16f,set=0,binding=0) uniform restrict image2D picture;
layout(push_constant,std430) uniform P{ivec2 size;ivec2 pad;} p;
const float TOP=96.;
bool broken(vec4 c){
	uvec4 e=floatBitsToUint(c)&uvec4(0x7f800000u);
	return e.x==0x7f800000u||e.y==0x7f800000u||e.z==0x7f800000u||e.w==0x7f800000u;
}
void main(){
	ivec2 at=ivec2(gl_GlobalInvocationID.xy);
	if(at.x>=p.size.x||at.y>=p.size.y)return;
	vec4 c=imageLoad(picture,at);
	bool bad=broken(c);
	if(!bad&&max(c.r,max(c.g,c.b))<=TOP)return;
	if(bad){
		c=vec4(0.,0.,0.,1.);
		for(int i=0;i<4;i++){
			ivec2 q=clamp(at+ivec2((i<2)?i*6-3:0,(i<2)?0:i*6-15),ivec2(0),p.size-1);
			vec4 n=imageLoad(picture,q);
			if(!broken(n)){
				c=n;
				break;
			}
		}
	}
	float most=max(c.r,max(c.g,c.b));
	if(most>TOP)c.rgb*=TOP/most;
	imageStore(picture,at,c);
}
"""
var rd:RenderingDevice
var shader:RID
var pipe:RID

func _init():
	effect_callback_type=EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	RenderingServer.call_on_render_thread(_build)

func _build():
	rd=RenderingServer.get_rendering_device()
	if rd==null:return
	var source=RDShaderSource.new()
	source.language=RenderingDevice.SHADER_LANGUAGE_GLSL
	source.source_compute=CODE
	var spirv=rd.shader_compile_spirv_from_source(source)
	if spirv.compile_error_compute!="":
		push_warning("clean_pixels: "+spirv.compile_error_compute)
		return
	shader=rd.shader_create_from_spirv(spirv)
	if shader.is_valid():pipe=rd.compute_pipeline_create(shader)

func _notification(what):
	if what==NOTIFICATION_PREDELETE and rd and shader.is_valid():rd.free_rid(shader)

func _render_callback(_type,data):
	if rd==null or !pipe.is_valid():return
	var buffers=data.get_render_scene_buffers()
	if buffers==null:return
	var size:Vector2i=buffers.get_internal_size()
	if size.x<1 or size.y<1:return
	var push=PackedInt32Array([size.x,size.y,0,0]).to_byte_array()
	for view in buffers.get_view_count():
		var slot=RDUniform.new()
		slot.uniform_type=RenderingDevice.UNIFORM_TYPE_IMAGE
		slot.binding=0
		slot.add_id(buffers.get_color_layer(view))
		var row=UniformSetCacheRD.get_cache(shader,0,[slot])
		var list=rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(list,pipe)
		rd.compute_list_bind_uniform_set(list,row,0)
		rd.compute_list_set_push_constant(list,push,push.size())
		rd.compute_list_dispatch(list,(size.x+7)/8,(size.y+7)/8,1)
		rd.compute_list_end()
