// Solo in hangar (Vestito accende il ramo AL_CHIUSO di vernice.gdshader; lì gli aerei non sono mai danneggiati). Le lampade della
// sala stanno dietro: un riflettore di taglio, fermo rispetto a chi guarda, fa scorrere i riflessi sulla lamiera mentre si gira attorno
#define SALA_RIFLESSI \
	ROUGHNESS *= 1.0 - min(lustro, 1.0) * mix(0.1, 0.2, m.b); \
	float nh = max(dot(normalize(NORMAL), normalize(normalize(vec3(-0.55, 0.45, 0.7)) + VIEW)), 0.0); \
	EMISSION = vec3(1.0, 0.95, 0.86) * (pow(nh, 90.0) * 1.1 + pow(nh, 14.0) * 0.12) * mix(0.6, 1.5, m.b) * lustro * (1.0 - smoothstep(0.65, 0.95, m.g)) * m.r * 3.5;
