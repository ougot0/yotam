shader_type spatial;
// Carrelage calculé à partir de la position dans le monde (pas besoin de texture).
uniform vec3 couleur : source_color = vec3(0.92);
uniform vec3 couleur_joint : source_color = vec3(0.62);
uniform float taille = 0.3;          // côté d'un carreau en mètres
uniform float joint = 0.004;         // largeur du joint en mètres
uniform float rugosite = 0.2;
uniform float variation = 0.04;      // différence de teinte entre carreaux
uniform float marbrure = 0.0;        // veines légères (sol)
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 n = abs(wn);
	vec2 uv = n.y > 0.5 ? wp.xz : (n.x > 0.5 ? wp.zy : wp.xy);
	vec2 g = uv / taille;
	vec2 f = fract(g);
	vec2 id = floor(g);
	float j = joint / taille;
	float m = step(j, f.x) * step(j, f.y) * step(f.x, 1.0 - j) * step(f.y, 1.0 - j);
	float v = (h(id) - 0.5) * variation;
	float veine = marbrure * (bruit(uv * 3.0 + id * 7.0) * 0.6 + bruit(uv * 9.0) * 0.4 - 0.5);
	ALBEDO = mix(couleur_joint, couleur + v + veine, m);
	ROUGHNESS = mix(0.85, rugosite + bruit(uv * 6.0) * 0.1, m);
	SPECULAR = 0.5;
}
