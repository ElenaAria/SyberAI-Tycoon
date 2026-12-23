extends Node
## Writes the licences of everything the packaged game contains.
func _ready() -> void:
	var to := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--to="): to = a.substr(5)
	var s := "SyberAI Tycoon contains the following software.\n\n==== Godot Engine ====\n\n" + Engine.get_license_text() + "\n"
	for c in Engine.get_copyright_info():
		s += "\n-- %s\n" % c.name
		for p in c.parts:
			s += "   (c) %s\n   License: %s\n" % ["; ".join(p.copyright), p.license]
	var all := Engine.get_license_info()
	for k in all:
		s += "\n---- License: %s ----\n%s\n" % [k, all[k]]
	s += "\n==== godot-sqlite (and SQLite, public domain) ====\n\n" + FileAccess.get_file_as_string("res://addons/godot-sqlite/LICENSE.md")
	var f := FileAccess.open(to, FileAccess.WRITE)
	f.store_string(s)
	f.close()
	get_tree().quit()
