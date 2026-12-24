shader_type spatial;
// Maasto: verteksiväri kertoo laikut (karike, sammal, multa, varvikko) ja tekstuurit pinnan. Karikkeen ja sammalen raja
// kulkee tekstuurien korkeuden (alfa) mukaan, joten se on lähellä terävä eikä liu'u väriliukumana. Kaukana tekstuurin
// toisto peitetään harvemmalla näytteellä.
uniform sampler2D karike : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sammal : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normaalit : filter_linear_mipmap_anisotropic, repeat_enable;  // RG karike, BA sammal
uniform float toisto = 0.42;  // toistoa metrillä
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 lin(vec3 c) {
	return pow(c, vec3(2.2));
}

void fragment() {
	float d = length(VERTEX);
	vec2 uv = wpos.xz * toisto;
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wpos.xz * toisto * 0.17;
	vec4 k = texture(karike, uv);
	vec4 s = texture(sammal, uv);
	vec4 k2 = texture(karike, uv2);
	vec4 s2 = texture(sammal, uv2);
	float kauko = smoothstep(6.0, 45.0, d);
	k = mix(k, k2, 0.35 + 0.4 * kauko);
	s = mix(s, s2, 0.35 + 0.4 * kauko);
	vec3 c = COLOR.rgb;
	float vihrea = clamp((c.g - c.r) * 7.0 + 0.5, 0.0, 1.0);
	float m = smoothstep(0.32, 0.68, vihrea + (s.a - k.a) * 0.45 + (s2.a - 0.5) * 0.3);
	// Tekstuurit jaetaan keskiarvollaan: verteksivärin sävy säilyy, tekstuuri tuo rakenteen.
	vec3 ka = mix(lin(c), vec3(0.062, 0.047, 0.031), 0.7) * k.rgb / vec3(0.056, 0.033, 0.018);
	vec3 sa = mix(lin(c), vec3(0.052, 0.066, 0.026), 0.55) * s.rgb / vec3(0.046, 0.066, 0.014);
	// Suuret laikut (40–150 m): ilmasta maa ei näytä toistuvalta kuviolta.
	float suuri = texture(sammal, wpos.xz * 0.0065).a * 0.6 + texture(karike, wpos.zx * 0.021).a * 0.4;
	float kirkkaus = mix(1.0, 0.62 + 0.80 * suuri, kauko);
	ALBEDO = kirkkaus * clamp(mix(min(ka, vec3(0.5)), min(sa, vec3(0.45)), m), 0.0, 1.0);
	vec4 n = texture(normaalit, uv);
	vec2 nn = (mix(n.rg, n.ba, m) * 2.0 - 1.0) * 0.85 * (1.0 - smoothstep(12.0, 60.0, d));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(nn.x, 0.0, -nn.y, 0.0)).xyz);
	ROUGHNESS = 0.96;
	SPECULAR = 0.2;
	AO = mix(0.55 + 0.45 * smoothstep(0.1, 0.55, mix(k.a, s.a, m)), 1.0, kauko);
	AO_LIGHT_AFFECT = 0.35;
}
