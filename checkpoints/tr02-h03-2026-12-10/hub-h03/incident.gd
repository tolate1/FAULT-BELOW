extends Node3D
## One local accident, once per level visit. Cosmetic only: no player impulses or colliders.

const CUE_TIMES := [0., .13, .32, .23, .86]
const CUE_NAMES := ["impact","clank","stones","burst","hiss"]
const THRESHOLD := 2.76
const DARK_FLOOR := .24
var prop: Node3D
var particles: Node3D
var fault_lamp: SpotLight3D
var guide_lamp: SpotLight3D
var pipe_rake: SpotLight3D
var original_fault := 0.
var original_guide := 0.
var lenses: Array[StandardMaterial3D] = []
var original_lenses: Array[float] = []
var audio: Array[AudioStreamPlayer3D] = []
var heard: Array[bool] = [false,false,false,false,false]
var trigger_count := 0
var elapsed := -1.
var lamplight := 1.
var visual_clock_only := false
var degraded_grid := false

func prepare(parts: Node3D, detail: Node3D, lamp: SpotLight3D, lens_tree: Node3D, guide: SpotLight3D) -> void:
	prop=detail
	particles=parts
	add_child(prop)
	add_child(particles)
	fault_lamp=lamp
	guide_lamp=guide
	original_fault=fault_lamp.light_energy
	original_guide=guide_lamp.light_energy
	# A side lobe of the same wall luminaire exposes the bore and brackets, not the path.
	pipe_rake=SpotLight3D.new()
	add_child(pipe_rake)
	pipe_rake.position=Vector3(-1.06,2.29,2.35)
	pipe_rake.look_at(Vector3(-1.37,2.17,.52))
	pipe_rake.light_color=Color("#d6c5a8")
	pipe_rake.spot_angle=25.
	pipe_rake.spot_range=2.46
	pipe_rake.spot_angle_attenuation=2.15
	pipe_rake.light_specular=.18
	pipe_rake.shadow_enabled=false
	for n in lens_tree.find_children("*","MeshInstance3D",true,false):
		var mi:=n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m:=mi.mesh.surface_get_material(i) as StandardMaterial3D
			if not m or not m.resource_name.to_lower().contains("opal amber"): continue
			var own := m.duplicate() as StandardMaterial3D
			mi.set_surface_override_material(i,own)
			own.emission_enabled=true
			own.emission=Color("#bd8b54") if degraded_grid else Color("#d4a775")
			own.emission_energy_multiplier=.57 if degraded_grid else .49
			lenses.append(own)
			original_lenses.append(own.emission_energy_multiplier)
	for i in range(5):
		var a:=AudioStreamPlayer3D.new()
		add_child(a)
		a.position=[Vector3(-1.28,2.55,.68),Vector3(-1.37,2.175,.54),Vector3(-.54,.47,.27),Vector3(-1.37,2.175,.54),Vector3(-1.37,2.175,.54)][i]
		a.unit_size=[1.8,1.4,1.3,1.25,1.1][i]
		a.max_distance=[7.5,5.8,5.4,5.1,4.5][i]
		a.volume_db=[-7.,-12.,-14.,-13.,-56.][i]
		a.max_polyphony=1
		a.stream=read_pcm("res://incident_assets/audio_"+CUE_NAMES[i]+".wav",i==4)
		audio.append(a)
	sample(-1.)

func advance(dt: float, player_position: Vector3) -> void:
	if visual_clock_only: return
	if elapsed<0.:
		if player_position.z>THRESHOLD or player_position.z<1.10 or absf(player_position.x)>1.45: return
		elapsed=0.
		trigger_count+=1
		print("INCIDENT_START at ",player_position)
	else:
		elapsed+=dt
	for i in range(CUE_TIMES.size()):
		if not heard[i] and elapsed>=CUE_TIMES[i]:
			heard[i]=true
			if audio[i].stream!=null: audio[i].play()
	if heard[4]: audio[4].volume_db=lerpf(-56.,-24.,smoothstep(.86,1.73,elapsed))
	sample(elapsed)

func sample(t: float) -> void:
	prop.call("tick",t)
	var out:Vector3=prop.call("outlet")
	particles.call("tick",t,out)
	for i in range(1,audio.size()):
		if i!=2: audio[i].position=out
	lamplight=read_fault(t)
	fault_lamp.light_energy=original_fault*lamplight
	pipe_rake.light_energy=(.07+.51*lamplight) if degraded_grid else (.20+.44*lamplight)
	for i in range(lenses.size()):
		lenses[i].emission_energy_multiplier=original_lenses[i]*lamplight

func read_fault(t: float) -> float:
	if degraded_grid:
		# Residual voltage sags only on this lamp and its spill; the egress supply stays independent.
		if t<0.: return .79
		var base_down:=lerpf(.79,.54,smoothstep(.04,1.79,t))
		var dip:=.69*node_pulse(t,.11,.39,.87)+.43*node_pulse(t,1.12,1.51,2.03)
		if t>=3.:
			var phase:=fposmod(t-3.0,23.5)
			dip+=.43*node_pulse(phase,1.06,1.40,2.07)
			dip+=.33*node_pulse(phase,8.20,8.52,9.04)
			dip+=.39*node_pulse(phase,15.90,16.13,16.91)
		return clampf(base_down-dip,.09,.79)
	# Earlier two-sag light curve, used only for the comparison scene.
	if t<0.: return 1.
	var base:=lerpf(1.,.51,smoothstep(.045,1.85,t))
	var sag_a:=.68*node_pulse(t,.13,.32,.59)
	var sag_b:=.54*node_pulse(t,.77,1.02,1.34)
	return clampf(base-sag_a-sag_b,DARK_FLOOR,1.)

func node_pulse(t: float, start: float, dip: float, end: float) -> float:
	return smoothstep(start,dip,t)*(1.-smoothstep(dip,end,t))

func read_pcm(path: String, looping: bool) -> AudioStreamWAV:
	# Known authored PCM but parse RIFF chunks, so imported and portable copies behave alike.
	if not FileAccess.file_exists(path):
		var imported:=load(path) as AudioStreamWAV
		if imported==null:return null
		var copy:=imported.duplicate() as AudioStreamWAV
		if looping:
			copy.loop_mode=AudioStreamWAV.LOOP_FORWARD
			copy.loop_begin=0
			copy.loop_end=copy.data.size()>>1
		return copy
	var bytes:=FileAccess.get_file_as_bytes(path)
	if bytes.size()<44 or bytes.slice(0,4).get_string_from_ascii()!="RIFF": return null
	var offset:=12
	var data:=PackedByteArray()
	var rate:=0
	while offset+8<=bytes.size():
		var key:=bytes.slice(offset,offset+4).get_string_from_ascii()
		var count:=bytes.decode_u32(offset+4)
		var start:=offset+8
		if count>bytes.size()-start: return null
		if key=="fmt " and count>=16:
			if bytes.decode_u16(start)!=1 or bytes.decode_u16(start+2)!=1 or bytes.decode_u16(start+14)!=16: return null
			rate=bytes.decode_u32(start+4)
		elif key=="data":
			data=bytes.slice(start,start+count)
		offset=start+count+(count%2)
	if rate<8000 or data.is_empty(): return null
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=data
	if looping:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0
		stream.loop_end=data.size()>>1
	return stream
