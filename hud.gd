extends Control
## The chasers' laptop: the sensors' real positions, seen from the side, with readings worked out from them.
var chase: Chase
var main: Node3D
var font: Font
const INK := Color(0.35, 1.0, 0.55)

func _process(_d: float) -> void:
	if visible: queue_redraw()
	var full := get_viewport_rect().size            # the C64 look gives this area its fine pixels
	var r := get_global_rect()
	main.c64.material.set_shader_parameter("fine", Vector4(r.position.x / full.x, r.position.y / full.y, r.end.x / full.x, r.end.y / full.y) if visible else Vector4())

func say(at: Vector2, s: String, c := INK, px := 24) -> void:
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, Color.BLACK if main.retro else Color(0.01, 0.035, 0.025, 0.86))
	draw_rect(box, INK * Color(1, 1, 1, 0.8), false, 3.0)
	var big: bool = main.retro                      # few large words when the pixels are fat
	if chase.t > Chase.OVER:
		survey(big)
		return
	var plot := Rect2(20, 70, 230, size.y - 90)
	say(Vector2(20, 46), "DOROTHY" if big else "DOROTHY  LIVE DATA", INK, 44 if big else 28)
	for i in 7:
		var gy := plot.end.y - plot.size.y * i / 6.0
		draw_line(Vector2(plot.position.x, gy), Vector2(plot.end.x, gy), INK * Color(1, 1, 1, 0.16), 1.0)
	var k := plot.size.y / 62.0
	var base := Vector2(plot.get_center().x, plot.end.y)
	var turn: float = main.time * 0.5               # the plot turns slowly
	var axis := Vector2(cos(turn), sin(turn))
	for i in 16:                                    # rings of the funnel as the sensors trace it
		var y := i * 3.6
		var c: Vector2 = main.centre(y)
		var at := base + Vector2(c.dot(axis) * k * 0.8, -y * k)
		var r: float = main.radius(y) * k * 0.8
		draw_set_transform(at, 0.0, Vector2(1, 0.22))
		draw_arc(Vector2.ZERO, r, 0, TAU, 28, INK * Color(1, 1, 1, 0.4), 1.5)
	draw_set_transform(Vector2.ZERO)
	for i in chase.flying:
		var p := chase.spots[i]
		if p.y > 60.0: continue
		var at := base + Vector2(Vector2(p.x, p.z).dot(axis) * k * 0.8, -p.y * k)
		if plot.has_point(at): draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), chase.cloud.get_instance_color(i).lightened(0.35))
	var mph := chase.top_speed * 3.2
	var grade := 0
	for lim in [73, 113, 158, 207, 261]: grade += int(mph >= lim)
	var x := plot.end.x + 24
	if big:
		say(Vector2(x, 130), "%d MPH" % mph, Color(1, 0.95, 0.5), 44)
		say(Vector2(x, 200), "F%d" % grade, Color(1, 0.4, 0.25), 60)
		return
	say(Vector2(x, 100), "SENSORS  %3d/%d" % [chase.flying, Chase.COUNT])
	say(Vector2(x, 145), "WIND     %3d MPH" % mph, Color(1, 0.95, 0.5))
	say(Vector2(x, 190), "CORE     %3d MB" % (1000.0 - 0.00118 * mph * mph), Color(0.4, 0.85, 1))
	say(Vector2(x, 235), "SCALE     F%d" % grade, Color(1, 0.45, 0.3))
	var state := "WAITING FOR UPLINK" if chase.flying == 0 else "RELEASING ..." if chase.flying < Chase.COUNT else "IT'S FLYING!" if chase.t < Chase.LEAVE else "SIGNAL FADING"
	if fmod(main.time, 0.8) < 0.55: say(Vector2(x, 290), state, Color.WHITE)

func survey(big: bool) -> void:
	say(Vector2(20, 46), "DAMAGE" if big else "DAMAGE SURVEY", INK, 44 if big else 28)
	var down := 0
	for b in main.buildings: down += int(b.hit >= 0.0 and main.time - b.hit < Damage.BACK)
	if big:
		say(Vector2(20, 130), "%d OF %d HIT" % [down, main.buildings.size()], Color(1, 0.4, 0.25), 44)
		say(Vector2(20, 200), "%d FLEW" % main.picked, Color(1, 0.95, 0.5), 44)
		return
	var names := {Barn = "BARN", Silo = "SILO", Pump = "WIND PUMP", BigTree = "OLD TREE"}
	var y := 88.0
	for b in main.buildings:
		var hurt: bool = b.hit >= 0.0 and main.time - b.hit < Damage.BACK
		say(Vector2(20, y), names[b.kind])
		say(Vector2(200, y), ("BURNT" if b.kind == "BigTree" else "DESTROYED") if hurt else "STANDING", Color(1, 0.4, 0.25) if hurt else INK)
		y += 32.0
	say(Vector2(20, y + 10), "TAKEN BY THE TWISTER  %d" % main.picked, Color(1, 0.95, 0.5))
	say(Vector2(20, y + 42), "BACK ON THEIR FEET    %d" % main.landed, Color(0.4, 0.85, 1))
	say(Vector2(20, y + 74), "LIGHTNING STRIKES     %d" % main.strikes, Color(1, 0.95, 0.5))
	if fmod(main.time, 0.8) < 0.55: say(Vector2(20, y + 112), "NEW ROTATION DETECTED!" if chase.t > 82.0 else "1 HOUSE, NOT FROM KANSAS", Color.WHITE)
