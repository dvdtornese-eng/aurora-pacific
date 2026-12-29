shader_type canvas_item;
// Il nome del gioco sfumato dall'alto in basso, crema e poi oro. L'ombra (scura) resta com'è.

uniform float alto = 40.0;                    // l'altezza del blocco di scritte
uniform vec3 sopra : source_color = vec3(0.99, 0.96, 0.88);
uniform vec3 sotto : source_color = vec3(1.0, 0.81, 0.45);   // non è l'ambra di VOLA: la prova nel browser cerca solo quella

varying float quota;

void vertex() {
	quota = VERTEX.y;
}

void fragment() {
	if (COLOR.r > 0.5) {
		COLOR.rgb = mix(sopra, sotto, smoothstep(0.38, 0.80, quota / max(alto, 1.0)));
	}
}
