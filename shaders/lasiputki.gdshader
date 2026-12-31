shader_type spatial;
// Lasiputki edestä: neste tummuu reunoihin, mustat rajarenkaat, metalliholkit päissä ja läpikuultava kupla, jolla on tumma
// taittoreuna. UV muutetaan putken mittoihin (koko), x pitkin putkea.
render_mode unshaded, cull_disabled;
uniform vec2 koko;
uniform float kupla = 0.0;
uniform float keskella = 0.0;

float soikio(vec2 p, float puolikas, float sade) {
	return length(vec2(max(abs(p.x) - puolikas + sade, 0.0), p.y)) - sade;
}

void fragment() {
	vec2 p = (UV - 0.5) * koko;
	float r = koko.y * 0.5;
	float y = p.y / r;
	float aa = fwidth(p.x) + fwidth(p.y);
	float kaari = sqrt(max(1.0 - y * y, 0.0));
	vec3 vari = mix(vec3(0.16, 0.24, 0.02), vec3(0.72, 0.88, 0.16), smoothstep(0.1, 0.95, kaari));
	vari += vec3(0.16, 0.14, 0.02) * smoothstep(0.35, 0.75, y) * smoothstep(1.0, 0.8, y);  // valo kertyy alareunaan
	float d = soikio(p - vec2(kupla, 0.0), 0.1, r * 0.7);
	vec3 sisus = mix(vec3(0.86, 0.93, 0.62), vec3(0.98, 1.0, 0.9), smoothstep(0.5, -0.5, y));
	sisus = mix(sisus, vec3(0.3, 1.0, 0.4), keskella * 0.8);
	vec3 reuna = mix(vec3(0.07, 0.13, 0.02), vec3(0.02, 0.3, 0.06), keskella);
	vec3 pinta = mix(reuna, sisus, smoothstep(-0.006, -0.02, d));
	vari = mix(vari, pinta, smoothstep(aa, -aa, d));
	float rengas = abs(abs(p.x) - 0.115 - 0.006 * kaari) - 0.0045;
	vari = mix(vari, vec3(0.03, 0.035, 0.02), smoothstep(aa, -aa, rengas) * 0.92);
	float holkki = koko.x * 0.5 - 0.035 - abs(p.x);
	vari = mix(vari, vec3(0.62, 0.6, 0.52) * (0.3 + 0.7 * kaari), smoothstep(aa, -aa, holkki));
	vari *= 1.0 - 0.45 * smoothstep(0.03, 0.0, holkki) * step(0.0, holkki);
	float kiilto = smoothstep(0.13, 0.03, abs(y + 0.5)) * smoothstep(koko.x * 0.5, koko.x * 0.5 - 0.06, abs(p.x));
	vari = mix(vari, vec3(1.0), kiilto * 0.6);
	ALBEDO = pow(vari, vec3(2.2));
	vec2 kulma = abs(p) - koko * 0.5 + r * 0.6;  // pyöristetyt päät
	ALPHA = smoothstep(aa, -aa, length(max(kulma, 0.0)) + min(max(kulma.x, kulma.y), 0.0) - r * 0.6 + aa);
}
