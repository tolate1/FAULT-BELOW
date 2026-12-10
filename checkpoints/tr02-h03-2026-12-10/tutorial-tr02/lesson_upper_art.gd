extends Node3D
## Lighting/wayfinding layer only. No collision changes and no extra shadow passes.

func prepare(world: Node3D) -> void:
	var retuned := 0
	for n in world.find_children("*","SpotLight3D",true,false):
		var l := n as SpotLight3D
		var p := l.global_position
		if p.distance_to(Vector3(-.80,3.916,-12.62)) < .23:
			# The overhead practical owns the aisle rather than burning a shape into the tool wall.
			l.look_at(Vector3(-.22,1.37,-13.02))
			l.light_color=Color("#d2d4c3")
			l.light_energy=1.16
			l.spot_range=4.6
			l.spot_angle=63.
			l.spot_angle_attenuation=2.3
			l.shadow_enabled=false
			retuned+=1
		elif p.distance_to(Vector3(-1.25,3.67,-11.81)) < .20:
			# Re-use the old spot behind a real shield, directed away from the wall and onto the bench.
			if OS.get_environment("TR02_WORKSHOP")=="old":
				l.global_position=Vector3(-2.019,3.434,-12.56)
				l.look_at(Vector3(-1.69,2.115,-12.56))
				l.light_color=Color("#dfcfad")
				l.light_energy=.78
				l.spot_range=2.22
				l.spot_angle=62.
				l.spot_angle_attenuation=2.45
			else:
				l.global_position=Vector3(-1.88,3.381,-12.54)
				l.look_at(Vector3(-1.93,2.19,-12.54))
				l.light_color=Color("#e0d2b7")
				l.light_energy=1.37
				l.spot_range=3.10
				l.spot_angle=65.
				l.spot_angle_attenuation=1.25
			l.shadow_enabled=false
			retuned+=1
		elif p.distance_to(Vector3(-.65,2.77,6.37)) < .12:
			l.light_energy *= .78
		elif p.distance_to(Vector3(.42,3.756,-4.52)) < .22:
			# Small aimed recovery on the first noses only; retain low power and the dark landing.
			l.look_at(Vector3(.70,.58,-3.55))
			l.light_energy*=1.07
			l.spot_angle=37.
	wall_practical()
	placard(Vector3(.00,2.394,3.752),Vector2(.88,.22),"post")
	placard(Vector3(1.39,2.720,-14.239),Vector2(.62,.241),"power")
	var stripe:=paint("#8c7752",.88)
	for zz in [-11.68,-12.51,-13.34]:
		var mm:=block(Vector3(.52,1.198,zz),Vector3(.039,.003,.178),stripe)
		mm.name="Short service aisle trace"
	print("LESSON_ART retuned_workbench=",retuned," placards=2 new_shadow_passes=0")

func paint(h:String,r:float=.82)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(h);m.roughness=r
	return m

func block(p:Vector3,s:Vector3,m:Material)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	var b:=BoxMesh.new();b.size=s
	n.mesh=b;n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n);n.position=p
	return n

func wall_practical()->void:
	var housing:Array[MeshInstance3D]=[]
	var frame:=paint("#43443b")
	var lip:=paint("#32372e")
	var lens:=paint("#aba488",.92)
	lens.emission_enabled=true
	lens.emission=Color("#dfcfab")
	lens.emission_energy_multiplier=.11
	housing.append(block(Vector3(-2.140,3.453,-12.56),Vector3(.16,.115,1.05),frame))
	housing.append(block(Vector3(-2.041,3.462,-12.56),Vector3(.075,.097,1.02),frame))
	housing.append(block(Vector3(-1.997,3.425,-12.56),Vector3(.038,.031,1.01),lip))
	block(Vector3(-2.043,3.391,-12.56),Vector3(.102,.009,.959),lens)
	for z in [-13.10,-12.02]:
		housing.append(block(Vector3(-2.172,3.468,z),Vector3(.140,.155,.067),lip))
		housing.append(block(Vector3(-2.098,3.499,z),Vector3(.009,.019,.021),frame))
	preload("res://r24_wall_practical.gd").mount(self,housing)

func placard(at:Vector3,size:Vector2,id:String)->void:
	var wear:=paint("#30382e")
	block(at+Vector3(0.,0.,-.014),Vector3(size.x+.021,size.y+.017,.027),wear)
	var path: String="res://lesson_art_"+id+".png"
	var texture: Texture2D
	if ResourceLoader.exists(path):
		texture=load(path) as Texture2D
	else:
		var art:=Image.load_from_file(path)
		if art!=null and not art.is_empty():
			art.generate_mipmaps()
			texture=ImageTexture.create_from_image(art)
	if texture==null:
		push_warning("TR02 missing physical placard: "+id)
		return
	var plate:=StandardMaterial3D.new()
	plate.albedo_texture=texture
	plate.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate.roughness=.94
	plate.emission_enabled=true
	plate.emission=Color("#faf0d8")
	plate.emission_texture=texture
	plate.emission_energy_multiplier=.075
	var mesh:=QuadMesh.new();mesh.size=size
	var mi:=MeshInstance3D.new();mi.mesh=mesh;mi.material_override=plate
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi);mi.position=at;mi.name="Fixed wayfinding sign "+id
	for dx in [-1.,1.]:
		for dy in [-1.,1.]:
			block(at+Vector3(dx*size.x*.472,dy*size.y*.40,.004),Vector3(.013,.013,.007),wear)
