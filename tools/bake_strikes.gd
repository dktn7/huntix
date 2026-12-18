extends SceneTree

# The two square sheets share four rows. The profile sheet has two passes
# stacked vertically. The scale is constant within a view, even in a lunge.
const ROOT := "res://tools/dabik/strikes/"
const CELL := Vector2i(320,384)
const SOLE := 374
const ORDER := [0,4,1,5,2,6,3,7]

func _initialize():
	var sources := []
	for file in ["keys","between","profile"]:
		var src := Image.load_from_file(ROOT+file+".png")
		if src == null:
			quit(1)
			return
		sources.append(src)
	var atlas := Image.create_empty(8*CELL.x,5*CELL.y,false,Image.FORMAT_RGBA8)
	for row in 5:
		for col in 8:
			var slot: int = ORDER[col]
			var profile := row == 4
			var src: Image = sources[2 if profile else slot/4]
			var step := src.get_width()/4.0
			var origin := Vector2(slot%4,slot/4 if profile else row)*step
			var box := Rect2i(Vector2i(origin.round()),Vector2i((origin+Vector2.ONE*step).round()-origin.round()))
			var piece := src.get_region(box)
			piece.convert(Image.FORMAT_RGBA8)
			key(piece)
			var bounds := piece.get_used_rect()
			if bounds.size.y < step*.66 or not Rect2i(Vector2i.ONE,box.size-2*Vector2i.ONE).encloses(bounds):
				push_error("Bad source margins at %d,%d" % [row,col])
				quit(1)
				return
			var size := roundi(step*(.83 if profile else 1.14))
			piece.resize(size,size,Image.INTERPOLATE_LANCZOS)
			var at := CELL*Vector2i(col,row)+Vector2i((CELL.x-size)/2,SOLE-roundi(bounds.end.y*size/step))
			var cell := Rect2i(CELL*Vector2i(col,row),CELL)
			if not cell.encloses(Rect2i(at+bounds.position*size/box.size.x,bounds.size*size/box.size.x)):
				push_error("Pose exceeds cell at %d,%d" % [row,col])
				quit(1)
				return
			var visible := cell.intersection(Rect2i(at,piece.get_size()))
			atlas.blit_rect(piece,Rect2i(visible.position-at,visible.size),visible.position)
	if not validate_grips(atlas):
		push_error("Check glove positions in grips.json")
		quit(1)
		return
	quit(atlas.save_png("res://base/strikes.png"))

func key(piece: Image):
	for y in piece.get_height():
		for x in piece.get_width():
			var c := piece.get_pixel(x,y)
			var spill := maxf(0.,c.g-maxf(c.r,c.b))
			if spill > .58:
				piece.set_pixel(x,y,Color.TRANSPARENT)
				continue
			var a := 1.-spill
			# Cool the warm grey plate to match the original idle armour.
			var cool := .07*(1.-c.r) if c.r-c.b < .08 else 0.
			piece.set_pixel(x,y,Color(c.r*(1.-cool)/a,(c.g-spill)/a,c.b*(1.+cool)/a,a))

# Grip references are offline handoff data. Hidden gloves have no point.
func validate_grips(atlas: Image) -> bool:
	var points = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"grips.json"))
	if not points is Array or points.size() != 40:
		return false
	for i in points.size():
		var row: Dictionary = points[i]
		if row.frame != i: return false
		for hand in ["striking","support"]:
			if row[hand] == null: continue
			var p := Vector2i(row[hand][0],row[hand][1])
			if not Rect2i(Vector2i.ZERO,CELL).has_point(p): return false
			var color := atlas.get_pixelv(CELL*Vector2i(i%8,i/8)+p)
			if color.a < .9 or color.r <= color.g or color.b < color.g:
				push_error("Check frame %d %s" % [i,hand])
				return false
	return true
