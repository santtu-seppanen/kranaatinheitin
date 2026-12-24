shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Kapea metsätie: kaksi vaaleaa soraista ajouraa, välissä ja pientareilla kuivaa heinää ja sammalta, reuna sulautuu
// epätasaisesti metsänpohjaan. UV.x = etäisyys tien keskeltä (m, + ja -), UV.y = matka tietä pitkin (m).
uniform sampler2D karike : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sammal : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normaalit : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sora : source_color = vec3(0.56, 0.51, 0.43);
uniform vec3 hiekka : source_color = vec3(0.45, 0.38, 0.29);
uniform vec3 heina : source_color = vec3(0.40, 0.36, 0.20);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hajonta(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float kohina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hajonta(i), hajonta(i + vec2(1.0, 0.0)), f.x), mix(hajonta(i + vec2(0.0, 1.0)), hajonta(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float d = length(VERTEX);
	float lahi = 1.0 - smoothstep(12.0, 50.0, d);
	vec2 w = wpos.xz;
	float iso = kohina(w * 0.35);
	float keski = kohina(w * 1.7 + 31.0);
	float pieni = kohina(w * 7.0);
	// Ajourien reuna aaltoilee; uran leveys ja kuluneisuus vaihtelevat matkalla.
	float x = abs(UV.x + (iso - 0.5) * 0.25);
	float ura = 1.0 - smoothstep(0.24, 0.52, abs(x - 0.86) + (keski - 0.5) * 0.26 + (pieni - 0.5) * 0.14);
	float kulunut = smoothstep(0.45, 0.8, kohina(vec2(UV.y * 0.09, 4.0))) * 0.55;  // paikoin keskikin on soralla
	ura = max(ura, kulunut * (1.0 - smoothstep(0.7, 1.2, x)) * smoothstep(0.25, 0.7, keski * 0.6 + pieni * 0.4));
	// Sora: kiviä eri sävyissä, isommat sorakivet harvassa ja kosteampi hiekka uran pohjalla.
	float kivi = hajonta(floor(w * 34.0));
	float murske = hajonta(floor(w * 13.0 + 7.0));
	vec3 pinta = mix(hiekka, sora, clamp(0.25 + 0.75 * keski + (iso - 0.5) * 0.5, 0.0, 1.0));
	pinta *= mix(1.0, 0.72 + 0.56 * kivi, lahi * 0.8);
	pinta *= mix(1.0, murske > 0.93 ? 1.35 : 1.0, lahi);
	pinta *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.2, abs(x - 0.86)));
	// Keskikohta ja pientareet: sama sammal ja karike kuin metsässä, kuivemman heinän sävyssä.
	vec4 k = texture(karike, w * 0.42);
	vec4 s = texture(sammal, w * 0.42);
	vec3 vihrea = mix(k.rgb * 1.5, s.rgb * 1.15, smoothstep(0.35, 0.65, iso * 0.6 + keski * 0.4));
	vihrea = mix(vihrea, heina * (0.65 + 0.7 * pieni), 0.5);
	ALBEDO = mix(vihrea, pinta, ura);
	float reuna = x + (keski - 0.5) * 0.7 + (pieni - 0.5) * 0.3;
	ALPHA = max(1.0 - smoothstep(1.25, 1.95, reuna), ura) * (1.0 - smoothstep(2.0, 2.25, abs(UV.x)));
	vec4 n = texture(normaalit, w * 0.42);
	vec2 nn = (n.rg * 2.0 - 1.0) * 0.6 * lahi * (1.0 - 0.6 * ura);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(nn.x, 0.0, -nn.y, 0.0)).xyz);
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
}
