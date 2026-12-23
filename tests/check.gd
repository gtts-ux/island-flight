extends Node
# Compiles every script without opening a window: godot --headless --path . res://tests/check.tscn
func _ready():
	var bad := 0
	for d in ["res://", "res://sim/", "res://planes/", "res://planes/pits/", "res://world/", "res://ui/", "res://audio/", "res://tests/", "res://tools/"]:
		for n in DirAccess.get_files_at(d):
			if n.ends_with(".gd") and not (load(d + n) as Script).can_instantiate(): print("BROKEN ", d + n); bad += 1
	print("scripts ok" if bad == 0 else "%d broken" % bad); get_tree().quit(bad)
