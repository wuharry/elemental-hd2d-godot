// 原點座標與法向量都在當前 3D 世界內。零向量表示未接上鄰區。
uniform vec3 route_plane = vec3(0.0);
// 崖壁裡的洞口在可走範圍中段。兩側斜收，讓遠處雪屋和另一座洞門保留在原地。
uniform vec2 route_flank = vec2(0.0);

bool route_cut(vec2 pos) {
	float side = dot(pos, vec2(-route_plane.y, route_plane.x)) - route_flank.x;
	float offset = clamp((abs(side) - 7.5) * 3.0, 0.0, 20.0) * route_flank.y;
	return dot(pos, route_plane.xy) > route_plane.z + offset + 0.00005;
}
