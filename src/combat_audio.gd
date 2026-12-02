extends Node

const RATE := 22050
# Duration, starting frequency, ending frequency, noise blend and peak gain.
const SOUNDS := {
 "fire": [0.105, 176.0, 60.0, 0.78, 0.52],
 "hit": [0.105, 675.0, 520.0, 0.16, 0.27],
 "reload": [0.22, 355.0, 210.0, 0.58, 0.27],
 "empty": [0.07, 265.0, 220.0, 0.65, 0.22],
 "damage": [0.22, 126.0, 73.0, 0.35, 0.42],
 "gate": [0.36, 110.0, 240.0, 0.25, 0.34],
}
const CAPTIONS := {
 "hit": "[Hit confirmed]",
 "reload": "[Reloading]",
 "empty": "[Weapon empty]",
 "damage": "[Taking damage]",
 "gate": "[Training gate opening]",
}
var players: Dictionary={}
var caption_label: Label
var captions_enabled: bool=false
var caption_deadline_ms: int=0
var caption_id: String=""

func _ready() -> void:
 for id in SOUNDS:
  var player:=AudioStreamPlayer.new()
  player.bus=&"SFX"
  player.max_polyphony=3 if id=="fire" else 1
  player.stream=make_stream(id)
  add_child(player)
  players[id]=player
 set_process(false)

func make_stream(id: String) -> AudioStreamWAV:
 var spec: Array=SOUNDS[id]
 var count:=roundi(float(spec[0])*RATE)
 var samples:=PackedByteArray()
 samples.resize(count*2)
 var noise:=RandomNumberGenerator.new()
 noise.seed=391
 var phase:=0.0
 var soft_noise:=0.0
 for i in range(count):
  var progress:=float(i)/count
  phase+=TAU*lerpf(spec[1],spec[2],progress)/RATE
  soft_noise=lerpf(soft_noise,noise.randf_range(-1.0,1.0),0.38)
  var envelope:=minf(1.0,float(i)/65.0)*pow(1.0-progress,2.4)
  var sample:=lerpf(sin(phase),soft_noise,spec[3])*float(spec[4])*envelope
  samples.encode_s16(i*2,roundi(clampf(sample,-1.0,1.0)*32767.0))
 var stream:=AudioStreamWAV.new()
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate=RATE
 stream.data=samples
 return stream

func trigger(id: String,text: String="") -> void:
 var player: AudioStreamPlayer=players.get(id)
 if is_instance_valid(player) and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")) and not AudioServer.is_bus_mute(0):
  if id=="fire" or not player.playing:
   player.play()
 if text.is_empty() or not captions_enabled or not is_instance_valid(caption_label):
  return
 # Keep urgent damage readable during automatic fire and back-to-back hits.
 var now:=Time.get_ticks_msec()
 if caption_id=="damage" and caption_deadline_ms-now>550 and id!="damage":
  return
 caption_id=id
 caption_deadline_ms=now+1350
 caption_label.text=text
 caption_label.show()
 set_process(true)

func _process(_delta: float) -> void:
 if Time.get_ticks_msec()>=caption_deadline_ms:
  clear_caption()

func clear_caption() -> void:
 caption_id=""
 caption_deadline_ms=0
 if is_instance_valid(caption_label):
  caption_label.hide()
 set_process(false)

func stop() -> void:
 for player in players.values():
  player.stop()
 clear_caption()
