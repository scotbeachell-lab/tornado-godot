extends Control
## Scroller, white over yellow with faded ends, as on the C64.
const TEXT := "TORNADO WARNING!   TAKE COVER ...    THE TWISTER THAT BROKE OUT OF A COMMODORE 64 HAS REACHED THE PC      SAME ROPE, SAME TUNE, SAME COW, A FEW BILLION MORE CYCLES      EVERY PIXEL OF THE FUNNEL IS MARCHED THROUGH REAL SMOKE      PRESS T TO SEND IN THE TRUCK, C TO GO BACK TO 1982, K TO THROW IN ANOTHER COW AND L FOR LIGHTNING      HOLD ON TO YOUR 1541 ...      GREETINGS TO EVERY STORM CHASER STILL TYPING LOAD\"*\",8,1                    "
const SIZE := 58
var font := SystemFont.new()
var x := 0.0
var widths: Array[float] = []
var total := 0.0

func _ready() -> void:
	font.font_names = PackedStringArray(["DejaVu Sans Mono", "Consolas", "Courier New", "monospace"])
	font.font_weight = 700
	for ch in TEXT:
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		widths.append(w)
		total += w
	x = size.x * 0.75

func _process(delta: float) -> void:
	x -= delta * 290.0
	if x < -total: x = size.x
	queue_redraw()

func _draw() -> void:
	var p := x
	for i in TEXT.length():
		if p > size.x: break
		if p > -SIZE and TEXT[i] != " ":
			var e: float = clamp(min(p, size.x - p - widths[i]) / 200.0, 0.0, 1.0)
			var at := Vector2(p, size.y - 92.0)
			draw_string(font, at + Vector2(4, 4), TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(0, 0, 0, e * 0.8))
			draw_string(font, at, TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(1.0, 0.93, 0.55, e))
		p += widths[i]
