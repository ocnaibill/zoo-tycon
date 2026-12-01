// Balanço ao vento para sprites de vegetação: desloca o topo do quad e deixa a base fixa.
shader_type canvas_item;

uniform float amplitude = 2.5;   // pixels na ponta do sprite
uniform float velocidade = 1.6;
uniform float fase = 0.0;

void vertex() {
	float topo = 1.0 - UV.y; // 1 no topo, 0 na base
	VERTEX.x += sin(TIME * velocidade + fase) * amplitude * topo * topo;
}
