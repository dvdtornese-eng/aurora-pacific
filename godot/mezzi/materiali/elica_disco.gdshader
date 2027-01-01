shader_type spatial;
// Le pale mosse, come le fissa una macchina da presa: in ogni punto copre quanto la pala è larga rispetto al giro intero (di più
// vicino al mozzo), con le strisce delle pale appena visibili e il cerchio giallo delle punte. Un quadrato solo, niente texture.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded, fog_disabled;     // nel browser luce e trasparenza si sommano dopo la curva dello schermo (vedi effetti/uscita.gdshaderinc)
#else
render_mode cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert, specular_disabled;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

const float LONTANO_COPRE = 0.55;       // quanto copre al meno il disco da lontano
uniform float raggio = 2.0;             // m
uniform float mozzo = 0.32;             // m
uniform float pale = 3.0;
uniform float corda = 0.36;             // m, larghezza media di una pala
uniform vec3 tinta : source_color = vec3(0.045, 0.045, 0.047);
uniform vec3 punte : source_color = vec3(0.62, 0.46, 0.08);
instance uniform float forza : hint_range(0.0, 1.0) = 0.0;
instance uniform float fase = 0.0;      // rad: le strisce girano piano, come le vede l'occhio a 60 immagini al secondo

varying vec4 v_aria;
varying vec2 v_posto;
#ifdef NEL_BROWSER
varying vec3 v_luce;                // sole e cielo insieme: il disco è un velo, basta una luce sola
#endif

void vertex() {
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_posto = VERTEX.xy;
#ifdef NEL_BROWSER
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_luce = sole_colore * abs(dot(n, sole_dir)) / PI + luce_cielo(vec3(0.0, 0.3, 0.0)) * 1.6;
#endif
}

void fragment() {
	float r = length(v_posto);
	float bordo = fwidth(r) + 0.01;
	float dentro = smoothstep(raggio, raggio - bordo * 2.0, r) * smoothstep(mozzo * 0.8, mozzo * 1.5, r);
	float copre = clamp(pale * corda * mix(0.75, 1.0, smoothstep(mozzo, raggio * 0.55, r)) / (TAU * max(r, 0.1)), 0.0, 0.7);
	float a = atan(v_posto.y, v_posto.x) - fase + r * 0.10;
	// dalla coda, dove sta chi vola, il disco resta un velo: davanti c'è il bersaglio. Di fianco e da davanti si vedono le pale mosse
	float in_mostra = 1.0 - smoothstep(0.80, 0.95, dot(NORMAL, VIEW) * (FRONT_FACING ? 1.0 : -1.0));
	float pala = pow(0.5 + 0.5 * cos(a * pale), mix(3.0, 5.0, in_mostra));
	float strisce = mix(0.72 + 0.56 * pala, 1.05 + 1.9 * pala, in_mostra);
	float lontano = smoothstep(60.0, 220.0, length(VERTEX));
	float punta = smoothstep(raggio - mix(0.115, 0.3, lontano), raggio - mix(0.095, 0.26, lontano), r);
	// di taglio il disco è più denso: lo sguardo lo attraversa per un tratto più lungo
	float taglio = clamp(0.35 / max(abs(dot(NORMAL, VIEW)), 0.18), 1.0, 1.8);
	float copertura_qui = clamp(copre * strisce * taglio * dentro * forza, 0.0, 0.9);
	// da lontano il velo si perde nel cielo e l'aereo sembra senza elica (Davide, 29/12): oltre qualche decina di metri si fa più denso
	copertura_qui = max(copertura_qui, LONTANO_COPRE * lontano * dentro * forza);
#ifdef NEL_BROWSER
	vec3 colore = mix(da_foto(mix(tinta, punte, punta * 0.8)) * v_luce, v_aria.rgb, v_aria.a);
	float dietro = uscita_dietro(-(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).y);
	vec4 esce = uscita_mista(gradazione(colore) * copertura_qui, copertura_qui, gradazione(v_aria.rgb * dietro));
	// quel conto suppone il mare sullo sfondo: contro campi e nuvole il disco spariva (F6F di op10-s2, 22/12). In mostra le pale
	// mosse coprono e basta, col loro colore
	esce = mix(esce, vec4(uscita_mista(gradazione(colore), 1.0, gradazione(v_aria.rgb * dietro)).rgb, copertura_qui), in_mostra);
	ALBEDO = esce.rgb;
	ALPHA = esce.a * step(0.004, copertura_qui);
#else
	ALBEDO = mix(tinta, punte, punta * 0.8);
	ROUGHNESS = 0.7;
	ALPHA = copertura_qui;
	FOG = v_aria;
#endif
}
