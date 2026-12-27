// Blade and terrain shaders share the same world-space swaths, palette
// and spring growth. Fine fibres are restricted to the ground itself.
float field_turf(vec4 meadow,vec4 tufts){
	return mix(.69*meadow.b+.31*tufts.r,.63*meadow.r+.37*meadow.g,.51);
}
float field_sun(vec4 meadow,vec4 tufts){
	return smoothstep(.22,.74,meadow.a*.36+meadow.g*.38+tufts.b*.26);
}
vec3 field_color(vec4 meadow,vec4 tufts,float sunlit,float turf,float md,float fiber,float growth){
	float brush=smoothstep(.18,.85,.58*meadow.b+.32*meadow.r+.1*tufts.a);
	vec3 spring_green=mix(vec3(.018,.125,.043),vec3(.109,.183,.017),sunlit);
	vec3 leafy=mix(vec3(.022,.082,.026),spring_green,brush);
	vec3 prairie=mix(vec3(.063,.115,.019),vec3(.211,.194,.026),sunlit);
	vec3 grass=mix(leafy,prairie,smoothstep(.36,.71,turf));
	grass*=.87+.185*tufts.a+.127*md+fiber;
	grass*=mix(vec3(1.),vec3(.74,.87,.81),smoothstep(.28,.92,meadow.g)*.43);
	vec3 fresh=mix(vec3(.028,.142,.046),vec3(.107,.215,.052),.69*sunlit+.31*brush);
	grass=mix(grass,fresh*(.83+.245*tufts.b+.82*fiber),growth*.67);
	return grass;
}
vec3 field_honey(vec4 meadow,vec4 tufts,float dry){
	vec3 gold=mix(vec3(.055,.122,.021),vec3(.209,.208,.044),smoothstep(.24,.80,.61*meadow.b+.39*tufts.a));
	return mix(gold,vec3(.33,.171,.039),dry);
}
vec3 field_moisture(vec3 grass,float dry_field,float clearing,float sod,float renewal){
	vec3 reed=mix(vec3(.023,.088,.034),vec3(.234,.159,.025),dry_field);
	return mix(grass,reed,clearing*(.18+.21*smoothstep(.42,.69,sod))*(1.-.41*renewal));
}
