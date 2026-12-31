shader_type spatial;
// Suuntaimen oliivinvihreä maali: hieman kirjava pinta, ja alakiskosta ja kulmista maali on kulunut kuparinruskeaksi.
// Verteksiväri on maalin väri (build.gd merge), kohta lasketaan suuntaimen omissa mitoissa (m).
varying vec3 kohta;

float satunnainen(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float kohina(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec2 e = vec2(0.0, 1.0);
	return mix(
		mix(mix(satunnainen(i), satunnainen(i + e.yxx), f.x), mix(satunnainen(i + e.xyx), satunnainen(i + e.yyx), f.x), f.y),
		mix(mix(satunnainen(i + e.xxy), satunnainen(i + e.yxy), f.x), mix(satunnainen(i + e.xyy), satunnainen(i + e.yyy), f.x), f.y), f.z);
}

void vertex() {
	kohta = VERTEX;
}

void fragment() {
	float n = kohina(kohta * vec3(90.0, 170.0, 130.0)) * 0.65 + kohina(kohta * 520.0) * 0.35;
	float kisko = smoothstep(-0.036, -0.05, kohta.y) * smoothstep(0.06, 0.02, abs(kohta.x));
	float raja = 0.83 - 0.2 * kisko;
	float kulunut = smoothstep(raja, raja + 0.03, n);
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * (0.8 + 0.4 * kohina(kohta * 1500.0) * kohina(kohta * 60.0) + 0.1);
	ALBEDO = mix(c, vec3(0.2, 0.085, 0.035), kulunut);
	METALLIC = 0.3 * kulunut;
	ROUGHNESS = mix(0.42, 0.55, kulunut);
}
