// Il colore del cielo di mattina in una direzione: lo usano il cielo e il mare (riflesso e foschia), così l'orizzonte combacia.
uniform vec3 sole_dir = vec3(0.6, 0.28, -0.75);
uniform vec3 zenit : source_color = vec3(0.16, 0.34, 0.60);
uniform vec3 medio : source_color = vec3(0.42, 0.62, 0.82);
uniform vec3 orizzonte : source_color = vec3(0.77, 0.81, 0.83);
uniform vec3 alba : source_color = vec3(0.98, 0.78, 0.55);
uniform vec3 luce_sole : source_color = vec3(1.0, 0.90, 0.72);

vec3 colore_cielo(vec3 d) {
	vec3 s = normalize(sole_dir);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(orizzonte, medio, smoothstep(0.0, 0.16, h));
	c = mix(c, zenit, smoothstep(0.10, 0.75, h));
	float verso = max(dot(d, s), 0.0);
	float verso_piano = max(dot(normalize(d.xz + vec2(1e-5)), normalize(s.xz)), 0.0);
	c = mix(c, alba, pow(verso_piano, 3.0) * (1.0 - smoothstep(0.0, 0.22, h)) * 0.75);
	c += luce_sole * (pow(verso, 8.0) * 0.12 + pow(verso, 90.0) * 0.35);
	return c;
}
