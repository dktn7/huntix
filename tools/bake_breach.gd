extends SceneTree

# Run with -- /path/to/legacy/assets at 0e381bc. Keep original files untouched.
func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	var source := args[0]
	var files := ["BuildingBlock_1","Building_3","debris-1"]
	var maps := ["T_Buildings_002Diffuse","BAKE_Buildings_002Emissive"]
	files.append_array(["BuildingBlock_2","BuildingBlock_18","BuildingBlock_19","BuildingBlock_24",
		"SateliteDish","Advertising_5","Advertising_7","Sidewalk_Chunk_2","Sidewalk_Tile_1",
		"construction-barrier","construction-cone","construction-light","light-curved","bridge-pillar"])
	files.append_array(["road-bridge","bridge-pillar-wide","kenny-crate"])
	for atlas in ["Buildings_001","Props","Roads"]:
		maps.append("T_"+atlas+"Diffuse")
		maps.append("BAKE_"+atlas+"Emissive")
	var palette := source.path_join("textures/props/city-breach/colormap.png")
	if DirAccess.copy_absolute(palette,ProjectSettings.globalize_path("res://art/breach/colormap.png")) != OK:
		quit(1)
		return
	for file in files:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var zone := "ruin-den" if file == "kenny-crate" else "city-breach"
		var path := source.path_join("models/world/"+zone+"/"+file+".glb")
		if doc.append_from_file(path,state) != OK:
			quit(1)
			return
		var scene := doc.generate_scene(state)
		var parts := scene.find_children("*","MeshInstance3D",true,false)
		if parts.size() != 1:
			quit(1)
			return
		var mesh: ArrayMesh = parts[0].mesh
		print(file," ",mesh.get_aabb()," ",parts[0].transform)
		if file == "debris-1":
			var mat := mesh.surface_get_material(0) as StandardMaterial3D
			var image := mat.emission_texture.get_image()
			image.resize(512,512,Image.INTERPOLATE_LANCZOS)
			image.generate_mipmaps()
			mat.emission_texture = ImageTexture.create_from_image(image)
		elif file != "kenny-crate":
			for surface in mesh.get_surface_count():
				mesh.surface_set_material(surface,null)
		if ResourceSaver.save(mesh,"res://art/breach/"+file+".res",ResourceSaver.FLAG_COMPRESS) != OK:
			quit(1)
			return
		scene.free()
	for tex in maps:
		var image := Image.load_from_file(source.path_join("textures/props/city-breach/"+tex+"- 4K.png"))
		image.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
		if image.save_webp("res://art/breach/"+tex+".webp",true,.96) != OK:
			quit(1)
			return
	quit()
