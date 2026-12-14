shader_type canvas_item;
// R3.5: lo que se dibuja sin mapa de normales (puertas, rejas, paredes de los interiores) recibe la luz 2D como el
// piso: con normal plana, la luz se atenúa con su altura (N·L). Sin esto, una antorcha reforzada para la luz 2D lo
// quemaba (Lighting.dress).
void fragment() {
	NORMAL = vec3(0.0, 0.0, 1.0);
}
