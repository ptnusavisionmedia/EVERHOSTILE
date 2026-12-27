shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;
// Sinar neraka dari matahari hitam: inti putih kekuningan di dalam selubung lidah api
// yang berpilin turun ke tanah.
// INSTANCE_CUSTOM: x = kekuatan, y = umur, z = 1 bila selubung luar.
varying float power;
varying float age;
varying float outer;
varying float along;
varying float angle;

void vertex() {
	// Bentuk melebarnya ada di modelnya: mengubah VERTEX di sini membuat sinar tidak
	// tergambar di sebagian driver (Intel HD 4600), tanpa pesan galat.
	power = INSTANCE_CUSTOM.x;
	age = INSTANCE_CUSTOM.y;
	outer = INSTANCE_CUSTOM.z;
	along = VERTEX.y + 0.5;
	angle = atan(VERTEX.z, VERTEX.x);
}

void fragment() {
	// Lidah api berpilin: sela-selanya bolong, jadi inti terang tetap terlihat.
	float twist = sin(angle * 3.0 + along * 9.0 + age * 22.0) + 0.6 * sin(angle * 2.0 - along * 15.0 - age * 29.0);
	float tongue = smoothstep(-0.15, 0.75, twist);
	float facing = abs(dot(normalize(NORMAL), VIEW));
	// Denyut turun di sepanjang inti.
	vec3 core = mix(vec3(1.0, 0.84, 0.30), vec3(1.0, 0.99, 0.88), 0.5 + 0.5 * sin(along * 17.0 + age * 40.0));
	vec3 shell = mix(vec3(0.62, 0.0, 0.04), vec3(1.0, 0.36, 0.02), tongue);
	ALBEDO = mix(core, shell, outer);
	float soft = mix(1.0, tongue * (0.55 + 0.4 * facing), outer);
	ALPHA = clamp(soft * power * (1.0 - 0.5 * smoothstep(0.82, 1.0, along)), 0.0, 1.0);
}
