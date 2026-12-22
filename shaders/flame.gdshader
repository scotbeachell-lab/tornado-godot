// Flames are solid glowing chips, so the smoke of the funnel hides them correctly.
shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() { ALBEDO = COLOR.rgb * 1.7; }
