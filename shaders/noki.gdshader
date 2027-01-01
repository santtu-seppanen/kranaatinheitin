shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled;
// Räjähtäneen ajoneuvon noki (material_overlay): tummin osumakohdassa, ylöspäin pidempi ja reunasta repaleinen.
uniform vec3 kohta;
uniform float sade = 1.0;
varying vec3 paikka;

float hila(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float kohina(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hila(i), hila(i + vec3(1, 0, 0)), f.x), mix(hila(i + vec3(0, 1, 0)), hila(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hila(i + vec3(0, 0, 1)), hila(i + vec3(1, 0, 1)), f.x), mix(hila(i + vec3(0, 1, 1)), hila(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	paikka = VERTEX;
}

void fragment() {
	vec3 d = (paikka - kohta) / sade;
	d.y *= d.y > 0.0 ? 0.65 : 1.2;
	float n = kohina(paikka * 5.0) * 0.6 + kohina(paikka * 13.0) * 0.4;
	ALBEDO = vec3(0.022, 0.019, 0.017);
	ROUGHNESS = 1.0;
	ALPHA = 0.94 * (1.0 - smoothstep(0.35, 1.0, length(d) + (n - 0.5) * 0.7));
}
