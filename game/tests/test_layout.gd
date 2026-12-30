extends SceneTree
## Geometry check for the real HUD at the supported minimum and common aspect ratios.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failed: int = 0
	for size: Vector2i in [Vector2i(960, 600), Vector2i(1152, 720), Vector2i(1600, 720)]:
		var viewport := SubViewport.new()
		viewport.size = size
		root.add_child(viewport)
		var scene: Node = load("res://scenes/movement.tscn").instantiate()
		viewport.add_child(scene)
		await process_frame
		await process_frame
		# Defined combat stats add a fourth line; test the expanded inspector as well.
		scene.battle.inspected_unit_id = 2
		await process_frame
		await process_frame
		var screen := Rect2(Vector2.ZERO, Vector2(size))
		for node: Node in scene.find_children("*", "Control", true, false):
			var control := node as Control
			if control.is_visible_in_tree() and not screen.encloses(control.get_global_rect()):
				failed += 1
				push_error("%s off screen at %s" % [control.name, size])
		if viewport.gui_get_focus_owner() == null:
			failed += 1
			push_error("No starting keyboard focus at %s" % size)
		var tuning: Control = scene.get_node("HUD/Root/AttackTuning")
		for panel_path: String in ["HUD/Root/Inspector", "HUD/Root/Controls"]:
			var panel: Control = scene.get_node(panel_path)
			if tuning.get_global_rect().intersects(panel.get_global_rect()):
				failed += 1
				push_error("Attack tuning overlaps %s at %s" % [panel.name, size])
		viewport.free()
	print("Layout: %d failed" % failed)
	quit(1 if failed else 0)
