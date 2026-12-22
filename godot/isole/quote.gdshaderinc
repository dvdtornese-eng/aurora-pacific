// La quota letta da una mappa a 16 bit, fra 0 e 1, interpolata fra i quattro punti vicini. Le texture R16 nel browser non
// esistono: il motore le converte in virgola mobile, e su quasi metà degli iPhone in quella corta, che su un monte sbaglia di
// mezzo metro. Lì GrigliaQuote passa gli stessi due byte nei canali R (basso) e G (alto) e l'interpolazione si fa qui.
#ifdef NEL_BROWSER
float quota_punto(sampler2D mappa, ivec2 p, ivec2 ultimo) {
	highp vec2 due = round(texelFetch(mappa, clamp(p, ivec2(0), ultimo), 0).rg * 255.0);
	return (due.r + due.g * 256.0) / 65535.0;
}
#endif

float quota_di(sampler2D mappa, vec2 uv) {
#ifdef NEL_BROWSER
	ivec2 lati = textureSize(mappa, 0);
	vec2 p = uv * vec2(lati) - 0.5;
	ivec2 i = ivec2(floor(p));
	vec2 f = p - floor(p);
	ivec2 fine = lati - 1;
	return mix(mix(quota_punto(mappa, i, fine), quota_punto(mappa, i + ivec2(1, 0), fine), f.x),
			mix(quota_punto(mappa, i + ivec2(0, 1), fine), quota_punto(mappa, i + ivec2(1, 1), fine), f.x), f.y);
#else
	return textureLod(mappa, uv, 0.0).r;
#endif
}
