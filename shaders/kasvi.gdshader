shader_type spatial;
render_mode cull_disabled;
// Havut, lehvistöt ja aluskasvit: alfaleikattu tekstuuri, tuulessa huojuva, valoa läpäisevä. Verteksiväri tummentaa sisäosat.
// Leikkausraja seuraa mipmap-tasoa: ilman sitä kaukaiset puut harvenisivat olemattomiin.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 savy : source_color = vec4(1.0);
uniform float huojunta = 0.04;  // huipun liike (osuus leveydestä)
uniform float vaihtelu = 0.25;  // sävyn vaihtelu yksilöittäin
varying vec3 vari;
varying vec3 vn;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 43758.5);
	float t = TIME * (0.9 + 0.5 * h) + o.x * 0.21 + o.z * 0.17;
	float y = clamp(VERTEX.y + 0.5, 0.0, 1.5);
	VERTEX.x += (sin(t) + 0.4 * sin(t * 2.7 + VERTEX.z * 3.0)) * huojunta * y * y;
	VERTEX.z += cos(t * 0.8) * huojunta * 0.6 * y * y;
	vari = COLOR.rgb * mix(vec3(1.0), vec3(0.75 + 0.6 * h, 0.8 + 0.4 * h, 0.8 + 0.25 * fract(h * 7.3)), vaihtelu * 2.0);
	vn = (MODELVIEW_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec4 t = texture(tex, UV);
	vec2 koko = vec2(textureSize(tex, 0));
	vec2 dx = dFdx(UV * koko);
	vec2 dy = dFdy(UV * koko);
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	if (t.a * (1.0 + lod * 0.28) < 0.5) {
		discard;
	}
	ALBEDO = t.rgb * vari * savy.rgb;
	NORMAL = normalize(vn);
	BACKLIGHT = ALBEDO * 0.5;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}
