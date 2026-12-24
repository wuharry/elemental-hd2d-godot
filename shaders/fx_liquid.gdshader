shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, specular_disabled, shadows_disabled;
// 桌機版水柱：背景透過水折射。
#define SOFT_CONTACT
#include "res://shaders/fx_liquid.gdshaderinc"
