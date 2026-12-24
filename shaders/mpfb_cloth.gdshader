shader_type spatial;
// MPFB-paita ja -housut: väri, kiilto ja tuulipuvun sivuraidat (lepoasennon normaalin mukaan, T-asento: kädet +-X).
uniform vec4 color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.96, 0.96, 0.98, 1.0);
uniform float stripes = 0.0;
uniform float triple = 1.0;
uniform float rough = 0.6;
uniform float hem_y = 0.97;  // jalat alle tämän, hihat |x| yli sleeve_x
uniform float sleeve_x = 0.22;
// Kuviokangas (maastopuku): valmiiksi paistettu kuvio UV:n mukaan, tex_scale = toistot kankaan UV-alueella.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float tex_scale = 0.0;
// Kankaan laskokset ja kudos lepoasennon mukaan kolmelta suunnalta: kaavan saumat eivät näy.
uniform sampler2D rypyt : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ryppy = 0.55;
varying vec3 lpos;
varying vec3 lnorm;

float band(float n, float center, float half_w) {
	return 1.0 - smoothstep(half_w, half_w + 0.012, abs(n - center));
}

void vertex() {
	lpos = VERTEX;
	lnorm = NORMAL;
}

void fragment() {
	vec3 c = color.rgb;
	if (tex_scale > 0.0) {
		c *= texture(tex, UV * tex_scale).rgb;
	}
	if (stripes > 0.5) {
		float s = 0.0;
		float leg_outer = lnorm.x * sign(lpos.x);
		float arm_top = lnorm.y;
		if (lpos.y < hem_y && leg_outer > 0.6) {
			s = triple > 0.5 ? max(band(lnorm.z, 0.0, 0.05), max(band(lnorm.z, 0.2, 0.05), band(lnorm.z, -0.2, 0.05))) : band(lnorm.z, 0.0, 0.16);
		} else if (abs(lpos.x) > sleeve_x && arm_top > 0.6) {
			s = triple > 0.5 ? max(band(lnorm.z, 0.0, 0.05), max(band(lnorm.z, 0.2, 0.05), band(lnorm.z, -0.2, 0.05))) : band(lnorm.z, 0.0, 0.16);
		}
		c = mix(c, stripe_color.rgb, s);
	}
	vec3 w = pow(abs(lnorm), vec3(3.0));
	w /= w.x + w.y + w.z;
	vec2 n = (texture(rypyt, lpos.zy * 2.2).rg * 2.0 - 1.0) * w.x + (texture(rypyt, lpos.xz * 2.2).rg * 2.0 - 1.0) * w.y
		+ (texture(rypyt, lpos.xy * 2.2).rg * 2.0 - 1.0) * w.z;
	NORMAL = normalize(NORMAL + vec3(n.x, n.y, 0.0) * ryppy);
	c *= 1.0 - 0.35 * clamp(length(n), 0.0, 1.0);  // laskosten pohjat tummempia
	c = mix(c, c * vec3(0.72, 0.62, 0.50), 0.5 * smoothstep(0.55, 0.15, lpos.y) * step(abs(lpos.x), 0.45));  // lahkeissa maata
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
