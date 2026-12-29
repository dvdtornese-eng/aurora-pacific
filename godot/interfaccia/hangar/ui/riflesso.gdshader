shader_type canvas_item;
// una lama di luce inclinata che attraversa il rettangolo, dentro i suoi angoli tondi

uniform float t = -1.0;
uniform float larga = 0.12;
uniform float forza = 0.2;
uniform float raggio = 0.0;
uniform float pendenza = 0.0;   // per i pezzi inclinati ad angoli tagliati (come StyleBoxFlat.skew.x); 0 = angoli tondi
uniform float taglio = 0.0;
uniform vec2 misura = vec2(100.0, 40.0);
uniform vec3 tinta : source_color = vec3(1.0, 0.93, 0.78);

void fragment() {
	float d = (UV.x + (0.5 - UV.y) * 0.22 - t) / larga;
	vec2 pos = UV * misura;
	vec2 meta = misura * 0.5;
	float fuori;
	if (taglio > 0.0) {
		vec2 k = abs(vec2(pos.x + pendenza * (pos.y - meta.y), pos.y) - meta) - meta;
		fuori = max(max(k.x, k.y), (k.x + k.y + taglio) * 0.7071);
	} else {
		vec2 q = abs(pos - meta) - (meta - vec2(raggio));
		fuori = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - raggio;
	}
	COLOR = vec4(tinta, forza * exp(-d * d) * (1.0 - smoothstep(-1.0, 0.5, fuori)));
}
