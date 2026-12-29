shader_type canvas_item;
// una lama di luce inclinata che attraversa il rettangolo, dentro i suoi angoli tondi

uniform float t = -1.0;
uniform float larga = 0.12;
uniform float forza = 0.2;
uniform float raggio = 0.0;
uniform vec2 misura = vec2(100.0, 40.0);
uniform vec3 tinta : source_color = vec3(1.0, 0.93, 0.78);

void fragment() {
	float d = (UV.x + (0.5 - UV.y) * 0.22 - t) / larga;
	vec2 q = abs(UV * misura - misura * 0.5) - (misura * 0.5 - vec2(raggio));
	float fuori = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - raggio;
	COLOR = vec4(tinta, forza * exp(-d * d) * (1.0 - smoothstep(-1.0, 0.5, fuori)));
}
