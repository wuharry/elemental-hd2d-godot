shader_type spatial;
#include "res://shaders/route_cut.gdshaderinc"

// 只投影的洞頂不能把隔壁山谷也蓋在陰影下。
void fragment() {
	if (route_cut((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz)) {
		discard;
	}
}
