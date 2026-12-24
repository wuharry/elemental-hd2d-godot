shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, specular_disabled, shadows_disabled, skip_vertex_transform;
// 手機版：不讀深度貼圖（會多一次整張畫面的複製），所以沒有接觸淡出。
#include "res://shaders/fx_soft.gdshaderinc"
