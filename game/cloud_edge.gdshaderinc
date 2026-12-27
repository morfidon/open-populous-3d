// Where solid things stand before a marched sheet, with their smoothed edges kept.
// One pixel holds up to four samples of the picture but the march knows one
// depth. So an edge pixel is marched twice: the sheet itself runs to the far
// side and lands on the samples behind `gate`, its twin (RIM, inverted depth
// test, see cloud_sea.gd) runs to the near side and lands on the others.
uniform sampler2D depth_map:hint_depth_texture,filter_nearest;
float standing(vec2 uv,bool rim,out float gate){
	ivec2 size=textureSize(depth_map,0);
	ivec2 at=min(ivec2(uv*vec2(size)),size-1);
	float close=0.;
	float away=1.;
	for(int y=-1;y<2;y++)for(int x=-1;x<2;x++){
		float d=texelFetch(depth_map,clamp(at+ivec2(x,y),ivec2(0),size-1),0).r;
		close=max(close,d);
		away=min(away,d);
	}
	gate=1.;
	if(close-away<=close*.05)return rim?-1.:texelFetch(depth_map,at,0).r;
	gate=(close+away)*.5;
	return rim?close:away;
}
