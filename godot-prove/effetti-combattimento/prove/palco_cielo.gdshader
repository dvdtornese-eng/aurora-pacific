shader_type sky;
#include "res://comune/aria.gdshaderinc"
void sky() {
	vec3 c = cielo_colore(normalize(vec3(EYEDIR.x, max(EYEDIR.y, 0.0), EYEDIR.z)));
	if (!AT_CUBEMAP_PASS) {
		c += sole_colore * 8.0 * smoothstep(0.99994, 0.99998, dot(EYEDIR, sole_dir)) * (1.0 - tempesta);
	}
	COLOR = c;
}
