// solo per chi ha un pezzo tagliato: qui c'è il discard (sulle schede a piastrelle costa a tutti, perciò sta a parte)
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
#define TAGLIO
#include "res://effetti/danni/aereo.gdshaderinc"
