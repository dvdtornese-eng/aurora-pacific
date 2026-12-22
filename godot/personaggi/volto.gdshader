shader_type spatial;
render_mode cull_back;
// La pelle del volto com'è nel modello, più gli occhi: quelli di Meshy sono dipinti e fermi, qui sotto le palpebre c'è un bulbo che si gira.
// UV2 è il riquadro degli occhi visto di fronte, 104 x 36 mm con lo zero in alto a sinistra; fuori dagli occhi vale -1 e legge il bordo, vuoto.
// `occhi`: rosso = dentro le palpebre, verde = altezza sopra la palpebra di sotto (12 mm = 1), blu = ombra delle palpebre e ciglia.

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D normali : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D occhi : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D iride : source_color, filter_linear_mipmap, repeat_disable;
/** centro dei due occhi nel riquadro, in mm */
uniform vec4 centri = vec4(20.5, 17.8, 83.2, 17.8);
uniform float raggio_iride = 5.6;
/** dove guardano: spostamento dell'iride in mm, x verso destra dell'immagine, y verso l'alto */
uniform vec2 sguardo = vec2(0.0);
/** quanto sono scese le palpebre: lo stesso valore della forma eyeBlink */
uniform float chiusura : hint_range(0.0, 1.0) = 0.0;
/** come è girata la testa nel mondo */
uniform mat3 testa = mat3(1.0);

const vec2 RIQUADRO = vec2(104.0, 36.0);
const float BULBO = 12.0;       // raggio dell'occhio, mm
const vec3 BIANCO = vec3(0.66, 0.62, 0.575);

void fragment() {
	vec3 pelle = texture(colore, UV).rgb;
	vec3 superficie = texture(orm, UV).rgb;
	vec3 o = texture(occhi, UV2).rgb;
	vec2 mm = UV2 * RIQUADRO;
	mm.y += chiusura * 0.93 * o.g * 12.0;       // la palpebra porta giù la pelle dipinta, non l'occhio che ci sta dietro
	vec2 dal_centro = mm - (UV2.x < 0.5 ? centri.xy : centri.zw);
	vec2 da_iride = dal_centro - vec2(sguardo.x, -sguardo.y);
	float r = length(da_iride) / raggio_iride;
	vec3 colore_iride = texture(iride, da_iride / (2.0 * raggio_iride) + 0.5).rgb;
	vec2 b = dal_centro / BULBO;
	float tondo = min(dot(b, b), 0.96);
	vec3 bulbo = mix(colore_iride, BIANCO * (1.0 - 0.30 * tondo), smoothstep(0.92, 1.06, r));

	ALBEDO = mix(pelle, bulbo, o.r) * o.b;
	ROUGHNESS = mix(superficie.g, 0.10, o.r);
	METALLIC = superficie.b * (1.0 - o.r);
	SPECULAR = 0.5 * mix(1.0, o.b, o.r);
	NORMAL_MAP = texture(normali, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 - o.r;
	// il bulbo è una sfera e la cornea, davanti all'iride, sporge ancora un po': è lei che tiene il punto di luce
	vec2 pendenza = b + da_iride / raggio_iride * 0.22 * (1.0 - smoothstep(0.75, 1.15, r));
	vec3 tonda = testa * vec3(pendenza.x, -pendenza.y, sqrt(max(1.0 - dot(pendenza, pendenza), 0.04)));
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(tonda, 0.0)).xyz), o.r));
}
