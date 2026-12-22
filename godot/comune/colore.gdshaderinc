// Aurora Pacific 3D: i colori fra i tre renderer. Gli shader del gioco fanno i conti in luce lineare, che è quello che
// vogliono Forward+ e Mobile. Il renderer Compatibility (il solo che c'è nel browser) è diverso in due punti (misurati con
// la 4.8, prova `prova_i_colori_sono_gli_stessi_nel_browser`): i colori letti con `source_color` restano quelli del file
// (sRGB) e ALBEDO, EMISSION e il COLOR del cielo li vuole in sRGB. FOG, LIGHT_COLOR, DIFFUSE_LIGHT e SPECULAR_LIGHT sono
// lineari dappertutto. Quindi, in ogni shader che fa dei conti:
//
//   vec3 c = da_foto(texture(foto, UV).rgb);     // letture e uniform con source_color
//   ALBEDO = al_motore(c * ao);                  // anche EMISSION e il COLOR di shader_type sky
//
// Uno shader che passa la foto così com'è ad ALBEDO non deve fare niente. Fuori dal browser le due funzioni non costano nulla.
// Nel browser le trasparenze si sommano dopo la curva dello schermo: un `blend_premul_alpha` va fatto `blend_mix`
// (ALBEDO non moltiplicato), se no i bordi escono chiari; vedi nuvole/sagome/sagoma.gdshader.
#ifndef COLORE_INCLUSO
#define COLORE_INCLUSO

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define NEL_BROWSER

vec3 da_foto(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

vec3 al_motore(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
}
#else
vec3 da_foto(vec3 c) {
	return c;
}

vec3 al_motore(vec3 c) {
	return c;
}
#endif

#endif
