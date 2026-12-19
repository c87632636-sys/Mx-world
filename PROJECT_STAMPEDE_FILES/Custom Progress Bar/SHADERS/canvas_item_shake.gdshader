shader_type canvas_item;

uniform float _synced_time;
uniform float amplitude: hint_range(0.0, 1.0);
uniform float speed: hint_range(0.0, 50.0);
void vertex() {
	// Called for every vertex the material is visible on.
	float time = TIME * (30. * speed);
	float wobbling = sin(time) * 40. * amplitude;
	float direction = sin(time / 2.);
	VERTEX += vec2(direction * wobbling,wobbling);
	//VERTEX += direction;
}