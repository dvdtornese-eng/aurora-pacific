// aerei con le facce dietro nascoste (come il materiale del .glb dello Zero)
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://effetti/danni/aereo.gdshaderinc"
