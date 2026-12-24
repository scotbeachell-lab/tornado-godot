extends Node
## Added to a copy of the project by capture.sh: saves frames FROM..TO as JPEG, several at a time.
var dir := ""
var from := 0
var to := 0
var n := -1
var jobs: Array[int] = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--grab="):
			var p := a.substr(7).split(",")
			dir = p[0]
			from = int(p[1])
			to = int(p[2])
	if dir == "": return
	AudioServer.set_bus_mute(0, true)
	RenderingServer.frame_post_draw.connect(_drawn)

func _drawn() -> void:
	n += 1
	if n >= from and n < to:
		var im := get_viewport().get_texture().get_image()
		var file := "%s/%05d.jpg" % [dir, n]
		jobs.append(WorkerThreadPool.add_task(func(): im.save_jpg(file, 0.93)))
		while jobs.size() > 8: WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
	elif n >= to:
		RenderingServer.frame_post_draw.disconnect(_drawn)
		while not jobs.is_empty(): WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
		get_tree().quit()
