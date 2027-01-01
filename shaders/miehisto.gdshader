shader_type spatial;
// Komppanian muiden heittimien paistettu miehistö ja kalusto (tools/paista_miehisto.gd). Kärjen alfa kertoo värin lajin:
// 1 = B.mergen kärkiväri sellaisenaan (kuten sen materiaalissa), 0,75 = materiaalin tai tekstuurin sRGB-väri (selaimen
// Compatibility-renderöijä ei muunna sitä), 0 = maastokuvion sävy. Yksi materiaali, joten heittimen miehistö on yksi piirtokutsu.
uniform sampler2D kuvio : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec3 c = COLOR.rgb;
	if (COLOR.a < 0.9 && !OUTPUT_IS_SRGB) {
		c = pow(c, vec3(2.2));
	}
	ALBEDO = COLOR.a < 0.5 ? c * texture(kuvio, UV).rgb : c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.3;
}
