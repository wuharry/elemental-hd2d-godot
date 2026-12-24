shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, specular_disabled, shadows_disabled;
// 手機版水柱：不讀畫面，用半透明的水色。
#include "res://shaders/fx_liquid.gdshaderinc"
