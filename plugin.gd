tool
extends EditorPlugin

var dock

func _enter_tree():
	dock = preload("res://addons/VPK-Fixer/VPK_Fixer.tscn").instance()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)

func _exit_tree():
	remove_control_from_docks(dock)
	dock.free()

func _fix_vpk(ud = null):
	var paths = get_editor_interface().get_selected_paths()

	for p in paths:
		if p.ends_with(".vpk"):
			_process_vpk(p)

func _process_vpk(path):
	var project_path = ProjectSettings.globalize_path("res://")
	var builds_dir = project_path + "Fixed_VPK"
	var global_vpk_path = ProjectSettings.globalize_path(path)

	var shell = ""
	var script_path = ""
	var args = []

	if OS.get_name() == "Windows":
		shell = "cmd.exe"
		script_path = project_path + "vita_vpk_pipeline.bat"
		# /c tells cmd to run the command and then terminate
		args = ["/c", script_path, global_vpk_path, builds_dir]
	else:
		# CachyOS / macOS logic
		shell = "bash"
		script_path = project_path + "vita_vpk_pipeline.sh"
		args = [script_path, global_vpk_path, builds_dir]

	var output = []
	var exit_code = OS.execute(shell, args, true, output)

	for line in output:
		print(line)

	if exit_code == 0:
		print("✔ VPK fixed successfully")
	else:
		push_error("VPK fix failed with code: " + str(exit_code))
