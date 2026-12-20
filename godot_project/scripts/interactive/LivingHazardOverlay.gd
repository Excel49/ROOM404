extends Control
## LivingHazardOverlay.gd
## Menggambar efek visual gangguan secara langsung di atas furnitur ruangan yang bermasalah
## (kecoak merayap di kasur, tikus di rak, tetesan cairan hijau, percikan kabel, asap ventilasi, dll).

const RoomEventActionScene = preload("res://scripts/interactive/RoomEventActionScene.gd")

var anim_t: float = 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta
	queue_redraw()

func _draw() -> void:
	if not GameState.has_unresolved_room_event():
		return
	var ev_id: String = str(GameState.current_room_event.get("id", ""))
	if ev_id.is_empty():
		return
	var ch: int = clampi(GameState.current_chapter, 1, 5)
	var zone: Dictionary = RoomEventActionScene.get_hazard_zone(ev_id, ch)
	var r: Rect2 = zone["rect"] as Rect2
	var c: Vector2 = zone["center"] as Vector2

	match ev_id:
		"roach_bed":
			for i in range(4):
				var ph: float = anim_t * (1.2 + float(i) * 0.25) + float(i) * 1.4
				var rx: float = lerpf(r.position.x + 36.0, r.end.x - 36.0, 0.5 + 0.42 * sin(ph))
				var ry: float = lerpf(r.position.y + 42.0, r.end.y - 26.0, float(i % 3) * 0.35 + 0.1 * cos(ph * 1.7))
				draw_circle(Vector2(rx, ry), 5.2, Color(0.24, 0.12, 0.06, 0.92))
				draw_circle(Vector2(rx + (4.2 if cos(ph) >= 0.0 else -4.2), ry - 1.0), 3.0, Color(0.16, 0.08, 0.04, 0.92))
		"rat_shelf", "rat_pack", "mutant_rat":
			var cnt: int = 3 if ev_id == "rat_pack" else 1
			var is_mut: bool = (ev_id == "mutant_rat")
			for i in range(cnt):
				var ph: float = anim_t * (1.6 + float(i) * 0.35) + float(i) * 2.1
				var rx: float = lerpf(r.position.x + 28.0, r.end.x - 28.0, 0.5 + 0.44 * sin(ph))
				var ry: float = r.position.y + 62.0 + float(i % 3) * 86.0
				if ry > r.end.y - 20.0:
					ry = r.end.y - 24.0
				var body_c := Color(0.44, 0.16, 0.18, 0.92) if is_mut else Color(0.36, 0.34, 0.32, 0.90)
				draw_circle(Vector2(rx, ry), 9.0, body_c)
				draw_circle(Vector2(rx + (8.0 if cos(ph) >= 0.0 else -8.0), ry - 1.5), 5.0, body_c)
				draw_circle(Vector2(rx + (10.0 if cos(ph) >= 0.0 else -10.0), ry - 2.5), 1.8, Color(1.0, 0.2, 0.2, 1.0) if is_mut else Color(0.1, 0.1, 0.1, 1.0))
		"green_pipe":
			var drop_y: float = lerpf(r.position.y + 24.0, r.end.y - 14.0, fmod(anim_t * 0.95, 1.0))
			draw_circle(Vector2(c.x, drop_y), 5.0, Color(0.28, 0.94, 0.38, 0.90))
			draw_rect(Rect2(c.x - 36.0, r.end.y - 14.0, 72.0, 10.0), Color(0.24, 0.84, 0.36, 0.55 + 0.20 * sin(anim_t * 3.0)), true)
		"short_circuit":
			var spark_a: float = 0.25 + 0.75 * absf(sin(anim_t * 14.0))
			if fmod(anim_t, 1.2) < 0.55:
				draw_circle(c, 12.0, Color(1.0, 0.86, 0.26, spark_a * 0.55))
				draw_line(c + Vector2(-12.0, -8.0), c + Vector2(8.0, 4.0), Color(1.0, 0.92, 0.38, spark_a), 2.5)
				draw_line(c + Vector2(10.0, -6.0), c + Vector2(-6.0, 10.0), Color(1.0, 0.72, 0.22, spark_a), 2.0)
		"gas_vent":
			for i in range(4):
				var p: float = fmod(anim_t * 0.55 + float(i) * 0.25, 1.0)
				var gx: float = c.x + sin(p * 5.0 + float(i)) * 18.0
				var gy: float = (r.position.y + 26.0) + p * 68.0
				draw_circle(Vector2(gx, gy), 10.0 + p * 12.0, Color(0.32, 0.86, 0.40, (1.0 - p) * 0.32))
		"toxic_mold":
			for i in range(4):
				var mx: float = c.x - 24.0 + float(i) * 16.0
				var my: float = c.y + float(i % 2) * 10.0
				draw_circle(Vector2(mx, my), 9.0 + 2.0 * sin(anim_t * 3.5 + float(i)), Color(0.16, 0.14, 0.22, 0.88))
		"final_quake":
			var sh: float = sin(anim_t * 16.0) * 2.0
			draw_polyline(PackedVector2Array([
				c + Vector2(-28.0 + sh, -22.0), c + Vector2(-8.0 + sh, -4.0),
				c + Vector2(-18.0 + sh, 12.0), c + Vector2(10.0 + sh, 26.0)
			]), Color(0.08, 0.06, 0.06, 0.88), 3.0)
