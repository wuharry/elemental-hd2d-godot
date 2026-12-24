shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled, specular_disabled;
// 桌機版：看得見冰後面被折射的背景。
#define SOFT_REFRACT
#include "res://shaders/fx_ice.gdshaderinc"
