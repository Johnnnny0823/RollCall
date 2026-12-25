shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Same look, but signs its pixels in the alpha channel. present.gdshader reads the marks:
// 0.5 is what the camera follows, placed to the nearest window pixel so it does not tremble;
// 0.875 is a companion. Where a mark should be and is not, scenery stands in front of them.
#define MOVER
#include "res://shaders/body.gdshaderinc"
