// Prajurit (tools/blender/soldier.py). CUSTOM0 = letak diam, CUSTOM1 = arah diam untuk tekstur.
// Jenis 2 = kain loreng, 3 = pita berwarna pemain, 4 = kulit dan kain halus tanpa retakan.
uniform sampler2D camo_map : source_color, filter_linear_mipmap, repeat_enable;
instance uniform vec3 dye : source_color = vec3(0.35, 0.38, 0.30);

// 51 tulang, masing-masing tiga baris matriks. Dihitung di sini karena rangka bawaan Godot
// memakan 2,6 ms per frame di GPU kecil, berapa pun jumlah segitiganya.
uniform vec4 bones[153];

varying vec3 dress;

void follow_bones(vec4 which, vec4 weight, inout vec3 v, inout vec3 n) {
	ivec4 b = ivec4(which * 255.0 + 0.5) * 3;
	weight /= max(dot(weight, vec4(1.0)), 0.001);
	vec4 x = bones[b.x] * weight.x + bones[b.y] * weight.y + bones[b.z] * weight.z + bones[b.w] * weight.w;
	vec4 y = bones[b.x + 1] * weight.x + bones[b.y + 1] * weight.y + bones[b.z + 1] * weight.z + bones[b.w + 1] * weight.w;
	vec4 z = bones[b.x + 2] * weight.x + bones[b.y + 2] * weight.y + bones[b.z + 2] * weight.z + bones[b.w + 2] * weight.w;
	v = vec3(dot(x, vec4(v, 1.0)), dot(y, vec4(v, 1.0)), dot(z, vec4(v, 1.0)));
	n = normalize(vec3(dot(x.xyz, n), dot(y.xyz, n), dot(z.xyz, n)));
}

vec3 uniform_kind(inout vec2 info) {
	vec3 kind = vec3(step(1.5, info.y) * step(info.y, 2.5), step(2.5, info.y) * step(info.y, 3.5), step(3.5, info.y));
	info.y *= step(info.y, 1.5);
	return kind;
}

// Kain, kulit, dan karet berwarna rata; hanya loreng yang memakai tekstur.
vec3 person_color(vec3 base, vec2 uv, float kind) {
	base = pow(base, vec3(0.92)) * 1.06;
	base = mix(base, texture(camo_map, uv * vec2(2.4, -2.4)).rgb, dress.x);
	return base * mix(vec3(1.0), dye * 1.15, dress.y);
}
