extends Node3D

# Below the parapet. Batch each block separately for camera culling.
var extent: AABB
var parts: Array[Transform3D] = []
var colors: Array[Color] = []

func piece(x,y,z,w,h,d,paint,roll := 0.0):
	parts.append(Transform3D(Basis(Vector3.BACK,roll)*Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)))
	colors.append(Color(paint))

func build(index: int):
	name = "LowerStreet%d" % index
	var heat := "c56540" if index == 3 else "8b6254"
	# Street, kerb and facing of the elevated deck.
	piece(0,-2.31,6,36,.38,14,"292638")
	piece(0,-1,-.16,36,2,.52,"242130")
	piece(0,-.38,.16,36,.14,.15,heat)
	for line in 2:
		for i in 10:
			var a := -.63-.07*line-.084*i*(10-i)*.34
			var b := -.63-.07*line-.084*(i+1)*(9-i)*.34
			piece(-7.6+i*.8,(a+b)*.5,.97,.84,.048,.06,"121120",atan2(b-a,.8))
	# Emergency reflectors fail in sequence along the blast path.
	for j in range(4-index):
		piece(2+j*2,-.54,.23,1.45,.21,.23,"51454a")
		piece(2+j*2,-.54,.36,1.15,.09,.04,"ffad61")
	for i in 12:
		piece(-16.5+i*3,-2.105,3.48,1.62,.025,.1,"b58d64")
		piece(-16.5+i*3,-2,6.1,2.96,.24,.38,"66606a")
	# Cantilevers support the barricades, pipes and collapsed rail.
	piece(0,-.14,.58,32,.28,1.24,"393441")
	for side in [-1,1]:
		piece(side*11.9,-.27,1.71,7.5,.51,3.44,"3d3440")
		piece(side*11.9,-.07,3.42,7.5,.09,.13,heat)
	if index==3:
		piece(0,-.32,1.45,17,.61,3.12,"302838")
	for x in [-15,-8,0,8,15]:
		piece(x,-1,.42,.76,2.05,.83,"373442")
		piece(x,-.38,.81,1.42,.49,.42,"524752")
		piece(x,-2.08,1.38,1.35,.05,1.45,"181725")
	# Windowless service cores and torn floor plates on the opposite side.
	for side in [-1,1]:
		var x: float = side*(10.45-index*.89)
		var width: float = 5.6+side*.83
		var h: float = 2.8+.43*((index+side)%3)
		piece(x,-1.67,8,width,.82,2.2,"302c39")
		# The broken facade faces the camera, leaving the road visible through it.
		for floor_y in [-.84,h-2]:
			piece(x+side*.4,floor_y,7.38,width-.75,.12,1.25,"443541")
			piece(x+side*.4,floor_y+.07,7.99,width-.75,.046,.09,heat)
		piece(x+side*1.4,-.61,7.27,.18,3.56,.19,"6e4d48",side*.47)
		for k in 4:
			var post: float = x-width*.46+k*width*.30
			var top: float = h-2+.37*((k+index)%3)
			piece(post,(top-2)*.5,6.65,.3,top+2,1.1,"53474b")
			piece(post,top+.32,6.65,.055,.86,.08,"221e2b",.16*k*side)
		piece(x,-.84,7.15,width,.24,2.5,"685253")
		piece(x+side*.95,h-2,7.1,width-1.45,.23,2.4,"59464a",side*.13)
		piece(x+side*.95,h-1.87,6,width-1.45,.05,.21,heat,side*.13)
		piece(x-side*1.8,-.56,6.38,.19,3.85,.23,"292632",side*.73)
	# Evacuation traffic was directed west. The lane ends in a cave-in.
	for i in range(index*2,8):
		var x := 15-i*4.0
		if index != 3 and x == -5: continue # Keep the pedestrian stripes clear.
		piece(x,-2.09,2.14,1.86,.025,.17,"cc9965")
		for k in [-1,1]:
			piece(x-.75,-2.09,2.14+k*.23,.76,.025,.16,"cc9965")
			parts[-1].basis = Basis(Vector3.UP,-k*.65)*parts[-1].basis
	if index == 3:
		for i in 13:
			piece(1+i*.65,-1.8+i*.055,3.4+sin(i),1.65,.65,2.7,"4c4047",sin(i*3.7)*.64)
	else:
		for i in 5:
			piece(-4+i*.52,-2.09,3,.32,.03,4.85,"988780")
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	box.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = box
	batch.instance_count = parts.size()
	for i in parts.size():
		batch.set_instance_transform(i,parts[i])
		batch.set_instance_color(i,colors[i])
	# Explicit bounds also work with the headless rendering server.
	extent = parts[0]*box.get_aabb()
	for part in parts:
		extent = extent.merge(part*box.get_aabb())
	batch.custom_aabb = extent
	var structure := MultiMeshInstance3D.new()
	structure.multimesh = batch
	structure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(structure)
	parts.clear()
	colors.clear()
