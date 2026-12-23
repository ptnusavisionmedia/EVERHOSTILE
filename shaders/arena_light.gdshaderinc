// Bulan, kilatan tembakan, dan lampu gerbang.
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		nl *= moon;
	}
	DIFFUSE_LIGHT += nl * LIGHT_COLOR / PI;
	float spec = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 8.0 + gloss * 56.0);
	SPECULAR_LIGHT += spec * nl * gloss * gloss * LIGHT_COLOR * 1.4 / PI;
}
