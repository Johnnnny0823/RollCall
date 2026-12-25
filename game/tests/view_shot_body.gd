extends Node
## Started by view_shot.gd.


func _ready() -> void:
	_all.call_deferred()


func _all() -> void:
	var a := OS.get_cmdline_user_args()
	var poses := ViewPoses.new()
	add_child(poses)
	await get_tree().process_frame
	var jobs: Array = []
	if a.size() == 2 and (a[0] == "all" or "," in a[0]):
		DirAccess.make_dir_recursive_absolute(a[1])
		for k: String in poses.all():
			if a[0] == "all" or k in a[0].split(","):
				jobs.append([k, "%s/%s_%dp.png" % [a[1], k, get_window().size.y]])
	else:
		for i in range(0, a.size() - 1, 2):
			jobs.append([a[i], a[i + 1]])
	for job: Array in jobs:
		poses.pose(job[0])
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_window().get_texture().get_image()
		im.save_png(job[1])
		print("%s  %s  %s" % [job[0], im.get_size(), job[1]])
	get_tree().quit(0)
