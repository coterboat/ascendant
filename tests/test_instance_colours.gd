extends "res://tests/test_case.gd"
## Every MultiMesh the model shader draws has white instance colours (Models.whiten). With custom data alone the Compatibility renderer
## can hand the shader a colour of zero, and the woods, villages and soldiers turned one flat colour, their textures gone.


func test_every_multimesh_with_custom_data_has_instance_colours() -> void:
	var custom := RegEx.create_from_string("(\\w+)\\.use_custom_data = true")
	var found := 0
	for file in DirAccess.get_files_at("res://world3d"):
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://world3d/" + file)
		for m in custom.search_all(text):
			found += 1
			var around := text.substr(maxi(m.get_start() - 200, 0), 500)
			assert_true(around.contains(m.get_string(1) + ".use_colors = true"), "%s: a MultiMesh with custom data and no colours: %s" % [file, m.get_string()])
		if text.contains("use_custom_data = true") and file != "spell_fx.gd":  # its own shader, its own colours
			assert_true(text.contains("Models.whiten("), "%s whitens them" % file)
	assert_true(found >= 10, "the scan saw them (%d)" % found)
