tool
extends VBoxContainer

const CONFIG_PATH = "res://addons/VPK-Fixer/config.json"

export var _path_field:NodePath
export var _browes_button:NodePath
export var _delete_checkbox:NodePath
export var _fix_button:NodePath
export var _copy_output_button:NodePath
export var _log_output:NodePath

onready var path_field:Node = get_node(_path_field) if has_node(_path_field) else null
onready var log_output:Node = get_node(_log_output) if has_node(_log_output) else null
onready var delete_checkbox:Node = get_node(_delete_checkbox) if has_node(_delete_checkbox) else null
onready var copy_output_button:Node = get_node(_copy_output_button) if has_node(_copy_output_button) else null
onready var browes_button:Node = get_node(_browes_button) if has_node(_browes_button) else null
onready var fix_button:Node = get_node(_fix_button) if has_node(_fix_button) else null

func _ready() -> void:
	browes_button.connect("pressed", self, "_on_Browse_pressed")
	delete_checkbox.connect("toggled", self, "_on_delete_toggled")
	fix_button.connect("pressed", self, "_on_Fix_pressed")
	copy_output_button.connect("pressed", self, "_on_Copy_Pressed")

	fix_button.icon = get_icon("Play", "EditorIcons")
	browes_button.icon = get_icon("Folder", "EditorIcons")
	copy_output_button.icon = get_icon("ActionCopy", "EditorIcons")

	# Load and apply saved state
	var settings = load_settings()
	if not settings.empty():
		path_field.text = settings.get("last_vpk_path", "")
		delete_checkbox.pressed = settings.get("delete_original", false)
		_log("Settings loaded from config.json")

func _on_delete_toggled(_button_pressed: bool) -> void:
	save_settings(path_field.text, _button_pressed)

func _on_Copy_Pressed() -> void:
	var text = log_output.get_text()
	OS.set_clipboard(text)
	_log("Copied log to clipboard")

func _on_Browse_pressed() -> void:
	var fd = FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.mode = FileDialog.MODE_OPEN_FILE
	fd.add_filter("*.vpk ; Vita Package")
	fd.rect_min_size = Vector2(900, 600)
	fd.connect("file_selected", self, "_on_file_selected")
	add_child(fd)
	fd.popup_centered()

func _on_file_selected(path) -> void:
	path_field.text = path
	_log("Selected: " + path)
	save_settings(path, delete_checkbox.pressed)

func _on_Fix_pressed() -> void:
	log_output.bbcode_text = ""

	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")

	var vpk_path = path_field.text

	if vpk_path == "":
		log_output.bbcode_text = ""
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		_log("No file selected")
		return

	var project_path = ProjectSettings.globalize_path("res://")
	var script_path = ProjectSettings.globalize_path(
		"res://addons/VPK-Fixer/vita_vpk_pipeline.sh"
	)
	var builds_dir = project_path + "Game_Builds"

	log_output.bbcode_text = "Running fix pipeline...\n\n"
#	_log("Running fix pipeline...")
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")

	var shell = "bash"
	var final_script = script_path
	var args = [script_path, vpk_path, builds_dir]

	if OS.get_name() == "Windows":
		shell = "cmd.exe"
		final_script = script_path.replace(".sh", ".bat")
		args = ["/c", final_script, vpk_path, builds_dir]

	var output = []
	var exit_code = OS.execute(shell, args, true, output)

	# Save state after a fix attempt too
	save_settings(vpk_path, delete_checkbox.pressed)

	_log("Exit code: " + str(exit_code))

	for line in output:
		_log(line)

	if exit_code == 0:
		_log("✔ Build complete")

		if delete_checkbox.pressed:
			var dir = Directory.new()
			dir.remove(vpk_path)
			_log("Deleted original VPK")
	else:
		_log("❌ Failed")

func _log(msg) -> void:
	log_output.append_bbcode( str(msg, "\n") )

func save_settings(vpk_path: String, delete_original: bool):
	var data = {
		"last_vpk_path": vpk_path,
		"delete_original": delete_original,
		"last_modified": OS.get_unix_time(),
	}

	var file = File.new()
	if file.open(CONFIG_PATH, File.WRITE) == OK:
		file.store_string(JSON.print(data, "  "))
		file.close()
		print("✔ Vita Fixer settings saved.")

func load_settings() -> Dictionary:
	var file = File.new()
	if not file.file_exists(CONFIG_PATH):
		return {}

	if file.open(CONFIG_PATH, File.READ) == OK:
		var json_result = JSON.parse(file.get_as_text())
		file.close()
		if json_result.error == OK:
			return json_result.result as Dictionary

	return {}
