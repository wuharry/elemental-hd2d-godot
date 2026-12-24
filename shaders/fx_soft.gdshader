shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, specular_disabled, shadows_disabled, skip_vertex_transform;
// 桌機版：和地面、角色接觸處依深度淡出。不接收場景陰影：陰影靠逐像素抖動取樣，在流動的煙上會變成一片網點。
#define SOFT_CONTACT
#include "res://shaders/fx_soft.gdshaderinc"
