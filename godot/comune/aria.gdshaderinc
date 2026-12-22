// Aurora Pacific 3D: l'aria. Un posto solo per il colore del cielo, l'aria tra la camera e un punto (prospettiva aerea) e
// l'ombra delle nuvole: lo includono mare, terreno, nuvole ed effetti, così orizzonte, foschia e riflessi combaciano sempre.
//
//   #include "res://comune/aria.gdshaderinc"
//   FOG = aria_verso(posizione_mondo, CAMERA_POSITION_WORLD);     // nei materiali: sostituisce la nebbia di Godot
//
// VERSIONE PROVVISORIA (base della prova): colori a gradiente. La sostituisce il componente `cielo/` con la tabella
// dell'atmosfera; i nomi e i parametri delle funzioni NON cambiano.
#ifndef ARIA_INCLUSA
#define ARIA_INCLUSA

global uniform vec3 origine;             // dove sta nella simulazione lo zero della scena: posizione vera = scena + origine
global uniform vec3 sole_dir;
global uniform vec3 sole_colore;        // luce diretta del sole (lineare, già con la forza), dopo l'atmosfera
global uniform float ora_giorno;
global uniform float buio;              // 0 giorno, 1 notte
global uniform float tempesta;          // 0 calmo, 1 temporale
global uniform float copertura;         // quanto cielo è coperto, 0..1
global uniform vec2 vento;              // metri al secondo, (x, z)
global uniform float tempo_mondo;       // secondi
global uniform float nebbia_densita;    // 1 = aria limpida dei tropici
global uniform sampler2D nuvole_ombra : repeat_disable, filter_linear;   // R: quanto sole passa (1 = tutto)
global uniform vec4 nuvole_ombra_rettangolo;                             // x0, z0, largo, lungo

// colore del cielo sereno (lineare, senza disco del sole) in una direzione unitaria
vec3 cielo_colore(vec3 dir) {
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 zenit = mix(vec3(0.07, 0.20, 0.48), vec3(0.002, 0.004, 0.012), buio);
	vec3 orizzonte = mix(vec3(0.50, 0.66, 0.78), vec3(0.010, 0.014, 0.028), buio);
	float basso = 1.0 - smoothstep(0.05, 0.45, sole_dir.y);
	orizzonte = mix(orizzonte, vec3(0.95, 0.55, 0.30) * (1.0 - buio), basso * 0.7 * (0.4 + 0.6 * max(dot(normalize(vec3(dir.x, 0.0, dir.z) + 1e-5), normalize(vec3(sole_dir.x, 0.0, sole_dir.z) + 1e-5)), 0.0)));
	vec3 c = mix(orizzonte, zenit, 1.0 - pow(1.0 - h, 4.0));
	float g = max(dot(dir, sole_dir), 0.0);
	c += sole_colore * (0.10 * pow(g, 12.0) + 0.25 * pow(g, 180.0)) * (1.0 - tempesta);
	vec3 grigio = mix(vec3(0.42, 0.47, 0.51), vec3(0.16, 0.19, 0.21), tempesta) * (1.0 - 0.97 * buio);
	return mix(c, grigio, smoothstep(0.45, 0.9, copertura));
}

// luce che arriva dal cielo su una superficie con questa normale (per materiali senza luce di Godot, es. nuvole e fumo)
vec3 luce_cielo(vec3 normale) {
	return mix(cielo_colore(vec3(0.0, 0.05, 1.0)) * 0.35, cielo_colore(vec3(0.0, 1.0, 0.0)) * 0.6 + cielo_colore(normalize(vec3(1.0, 0.3, 0.0))) * 0.4, normale.y * 0.5 + 0.5);
}

// l'aria tra camera e punto: rgb = colore, a = quanto copre (da scrivere in FOG)
vec4 aria_verso(vec3 punto, vec3 camera) {
	vec3 v = punto - camera;
	float d = length(v);
	vec3 dir = v / max(d, 0.001);
	// densità che cala con la quota (scala 1800 m), integrata lungo il raggio
	float k = 1.0 / 1800.0, dy = dir.y * d * k;
	float medio = exp(-max(camera.y, 0.0) * k) * (abs(dy) > 1e-3 ? (1.0 - exp(-dy)) / dy : 1.0);
	float a = 1.0 - exp(-d * medio * 4.2e-5 * nebbia_densita);
	return vec4(cielo_colore(normalize(vec3(dir.x, max(dir.y, 0.02), dir.z))), clamp(a, 0.0, 1.0));
}

// quanto sole arriva a terra in quel punto dopo le nuvole (1 = tutto)
float sole_tra_nuvole(vec3 punto) {
	vec2 p = punto.xz + origine.xz - sole_dir.xz / max(sole_dir.y, 0.15) * punto.y;
	vec2 uv = (p - nuvole_ombra_rettangolo.xy) / nuvole_ombra_rettangolo.zw;
	vec2 b = smoothstep(vec2(0.0), vec2(0.05), uv) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - uv);
	return mix(1.0, texture(nuvole_ombra, uv).r, b.x * b.y);
}

#endif
