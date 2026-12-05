// Matériau des aliments : cuisson progressive et découpe en tranches.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D texture_albedo : source_color, filter_linear_mipmap;
uniform vec4 teinte : source_color = vec4(1.0);
uniform bool a_texture = true;
// 0 = cru, 1 = cuit, 2 = brûlé
uniform float cuisson = 1.0;
uniform bool cuisable = false;
// découpe : on ne garde que la partie entre min et max (axe X local)
uniform float coupe_min = -1000.0;
uniform float coupe_max = 1000.0;

varying vec3 pos_locale;

void vertex() {
	pos_locale = VERTEX;
}

void fragment() {
	if (pos_locale.x < coupe_min || pos_locale.x > coupe_max) {
		discard;
	}
	vec3 c = teinte.rgb;
	if (a_texture) {
		c *= texture(texture_albedo, UV).rgb;
	}
	if (cuisable) {
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		vec3 cru = vec3(0.78, 0.30, 0.32) * (0.55 + lum * 0.9);
		vec3 brule = c * 0.18;
		c = cuisson < 1.0 ? mix(cru, c, smoothstep(0.0, 1.0, cuisson)) : mix(c, brule, clamp(cuisson - 1.0, 0.0, 1.0));
	}
	ALBEDO = c;
	ROUGHNESS = cuisable ? mix(0.35, 0.7, clamp(cuisson, 0.0, 1.0)) : 0.6;
	SPECULAR = 0.4;
}
