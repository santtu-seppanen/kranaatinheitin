shader_type spatial;
// Kulunut maali: naarmut ja laikut rungon reunoissa paljastavat ruskean pohjan ja metallin.
uniform vec3 vari : source_color;
uniform float siemen = 0.0;
varying vec3 kohta;

float satunnainen(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + siemen) * 43758.5453);
}

float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(satunnainen(i), satunnainen(i + vec2(1.0, 0.0)), f.x),
		mix(satunnainen(i + vec2(0.0, 1.0)), satunnainen(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	kohta = VERTEX;
}

void fragment() {
	vec2 p = kohta.yx;  // kapselin pituus on paikallinen Y
	float n = kohina(p * vec2(14.0, 26.0)) * 0.6 + kohina(p * vec2(45.0, 70.0)) * 0.4;
	float reuna = smoothstep(0.1, 0.15, length(vec2(max(abs(p.x) - 0.32, 0.0), p.y)));
	float kulunut = smoothstep(0.69, 0.73, n + reuna * 0.12);
	float paljas = smoothstep(0.79, 0.84, n + reuna * 0.12);
	vec3 c = vari * (0.86 + 0.28 * kohina(p * 120.0));
	c = mix(c, vec3(0.16, 0.075, 0.03), kulunut);
	c = mix(c, vec3(0.23, 0.17, 0.11), paljas);
	ALBEDO = c;
	METALLIC = paljas * 0.4;
	ROUGHNESS = mix(0.45, 0.7, kulunut);
	SPECULAR = 0.5;
}
