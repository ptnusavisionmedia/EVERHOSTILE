// Gerak senjata fantasy. Datanya dibuat tools/blender/alive.py dan tersimpan di tiap titik:
// CUSTOM0 = arah dan lebar goyangan, w = tempo (bilangan bulat) + fase (pecahan);
// CUSTOM1 = titik engsel, w = lebar ayunan (radian) atau 10 + kecepatan putar;
// CUSTOM2 = sumbu putar, w = fase ayunan (kali PI).
// Senjata klasik dan model skill tidak punya data ini, jadi tetap diam.
uniform float life = 1.0;               // 0 = diam (pilihan kurangi gerak)
instance uniform float fire = 0.0;      // hentakan tembakan 0..1
instance uniform float wound = 0.0;     // tambahan putaran yang terkumpul selama menembak

vec3 turn_by(vec3 v, vec3 axis, float s, float c) {
	return v * c + cross(axis, v) * s + axis * dot(axis, v) * (1.0 - c);
}

void relic_move(inout vec3 at, inout vec3 normal, vec4 sway, vec4 turn, vec4 axle) {
	if (dot(axle.xyz, axle.xyz) > 0.5) {
		vec3 axis = normalize(axle.xyz);
		float angle;
		if (turn.w > 9.0) {
			angle = ((turn.w - 10.0) * TIME + wound) * life;
		} else {
			float beat = TIME * 2.1 + axle.w * PI;
			angle = turn.w * (sin(beat) * 0.75 + sin(beat * 2.0 + 0.7) * 0.25 + fire * 1.6) * life;
		}
		float s = sin(angle);
		float c = cos(angle);
		at = turn.xyz + turn_by(at - turn.xyz, axis, s, c);
		normal = turn_by(normal, axis, s, c);
	}
	float pace = floor(sway.w) * 0.55 * TIME;
	float phase = fract(sway.w) * TAU;
	// Dua gelombang yang temponya tidak sejalan, ditambah ayunan ke samping: geraknya tidak terlihat berulang.
	float wave = sin(pace + phase) * 0.72 + sin(pace * 1.63 + phase * 2.0) * 0.28;
	at += (sway.xyz * wave + sway.zxy * cos(pace * 0.81 + phase) * 0.35) * (1.0 + fire * 0.9) * life;
}
