extends SceneTree
func _initialize():
	var folder := OS.get_cmdline_user_args()[0]
	var dest := "res://shaders/gallery/interfaces/receivers/"
	DirAccess.make_dir_recursive_absolute(dest)
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".bin"): continue
		var data := FileAccess.get_file_as_bytes(folder.path_join(file))
		assert(data.size() == 256*256*6)
		var img := Image.create_from_data(256,256,false,Image.FORMAT_RGBH,data)
		var error := ResourceSaver.save(img, dest + file.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error("Cannot save " + file)
			quit(1)
			return
	quit()
