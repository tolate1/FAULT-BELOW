extends Node3D
## Cosmetic rig. Never writes collision, movement, health or encounter state.
const Wardrobe=preload("res://src/enemy_figure_model.gd")
const Cloth=preload("res://src/enemy_cloth.gdshader")
const Atlas=preload("res://assets/enemy_materials/wardrobe_atlas.png")
const Relief=preload("res://assets/enemy_materials/wardrobe_relief.png")
const P07Detail=preload("res://assets/enemy_materials/p07_reference_detail.png")
const Contact=preload("res://src/enemy_contact.gdshader")
static var contact_mat: ShaderMaterial
static var contact_shape: QuadMesh

var keeper: bool
var actor: CharacterBody3D
var shades: ShaderMaterial
var pelvis: Node3D
var chest: Node3D
var head: Node3D
var apron_front: Node3D
var apron_back: Node3D
var apron_surface: ShaderMaterial
var knee_forward: float=0.0
var contact: Array[MeshInstance3D]=[]
var shoulders: Array[Node3D]=[]
var elbows: Array[Node3D]=[]
var thighs: Array[Node3D]=[]
var shins: Array[Node3D]=[]
var shoes: Array[Node3D]=[]
var hip_y: float
var width: float
var leg_u: float
var leg_l: float
var phase: float=0.0
var ambient: float=0.0
var gait: float=0.0
var anticipation: float=0.0
var visual_scale: float=1.0
var initialized: bool=false
var facing_started: bool=false
var current_tint:=Color.WHITE
var current_signal_strength: float=0.0

func make_part(parent: Node3D, at: Vector3, id: String, costume: String) -> Node3D:
 var hinge:=Node3D.new()
 hinge.name=id
 parent.add_child(hinge)
 hinge.position=at
 var model:=MeshInstance3D.new()
 model.mesh=Wardrobe.mesh(costume,keeper)
 model.material_override=shades
 hinge.add_child(model)
 return hinge

func mount(parent: CharacterBody3D, actor_height: float, heavy: bool) -> void:
 keeper=heavy
 actor=parent
 name="SumpkeeperRig" if keeper else "ArchivistRig"
 shades=ShaderMaterial.new()
 shades.shader=Cloth
 shades.set_shader_parameter("wardrobe_atlas",Atlas)
 shades.set_shader_parameter("wardrobe_relief",Relief)
 shades.set_shader_parameter("p07_detail",P07Detail)
 shades.set_shader_parameter("is_p07",keeper)
 parent.add_child(self)
 visual_scale=actor_height/(1.82 if keeper else 1.83)
 scale=Vector3.ONE*visual_scale
 leg_u=0.367 if keeper else 0.438
 leg_l=0.371 if keeper else 0.463
 hip_y=0.822 if keeper else 0.945
 width=0.156 if keeper else 0.094
 pelvis=make_part(self,Vector3.UP*hip_y,"Pelvis","hips")
 if keeper:
  apron_front=make_part(pelvis,Vector3.ZERO,"ApronFront","apron_front")
  apron_back=make_part(pelvis,Vector3.ZERO,"ApronBack","apron_back")
  apron_surface=shades.duplicate()
  apron_front.get_child(0).material_override=apron_surface
 if contact_mat==null:
  contact_mat=ShaderMaterial.new()
  contact_mat.shader=Contact
  contact_shape=QuadMesh.new()
  contact_shape.size=Vector2(0.24,0.41)
 chest=make_part(self,Vector3.UP*(1.015 if keeper else 0.970),"Chest","chest")
 head=make_part(chest,Vector3.UP*(0.486 if keeper else 0.547),"Head","head")
 for side in [-1,1]:
  var tag: String="L" if side<0 else "R"
  var shoulder:=make_part(chest,Vector3(side*(0.326 if keeper else 0.202),0.399 if keeper else 0.481,0.008),"Shoulder"+tag,"upper_arm")
  var elbow:=make_part(shoulder,Vector3.DOWN*(0.314 if keeper else 0.283),"Elbow"+tag,"lower_arm")
  make_part(elbow,Vector3.DOWN*(0.294 if keeper else 0.270),"Hand"+tag,"hand")
  shoulders.append(shoulder)
  elbows.append(elbow)
  thighs.append(make_part(self,Vector3.ZERO,"Thigh"+tag,"upper_leg"))
  shins.append(make_part(self,Vector3.ZERO,"Shin"+tag,"lower_leg"))
  shoes.append(make_part(self,Vector3.ZERO,"Foot"+tag,"shoe"))
  var shadow:=MeshInstance3D.new()
  shadow.mesh=contact_shape
  shadow.material_override=contact_mat
  shadow.rotation.x=-PI*0.5
  shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(shadow)
  contact.append(shadow)
 initialized=true
 update_pose(0.0,0.0,false)

func set_signal(value: Color, strength: float) -> void:
 if not initialized or (value==current_tint and is_equal_approx(strength,current_signal_strength)): return
 current_tint=value
 current_signal_strength=strength
 shades.set_shader_parameter("signal_tint",value)
 shades.set_shader_parameter("signal_amount",strength)
 if apron_surface!=null:
  apron_surface.set_shader_parameter("signal_tint",value)
  apron_surface.set_shader_parameter("signal_amount",strength)

func _process(delta: float) -> void:
 if not initialized or not is_instance_valid(actor): return
 # Actual slide velocity tracks stairs, walls and stops; not the desired AI speed.
 var motion:=actor.get_real_velocity()*Vector3(1,0,1)
 var speed:=motion.length()
 var reads_attack: bool=actor.windup>0.0
 var facing:=motion
 if reads_attack:
  facing=actor.aim_direction*Vector3(1,0,1)
 elif speed<0.13 and actor.ai_state=="engaged" and is_instance_valid(actor.target):
  facing=(actor.target.global_position-actor.global_position)*Vector3(1,0,1)
 if facing.length_squared()>0.012:
  var direction:=atan2(-facing.x,-facing.z)
  if not facing_started:
   rotation.y=direction
   facing_started=true
  else:
   rotation.y=lerp_angle(rotation.y,direction,1.0-exp(-delta*(13.0 if keeper else 16.0)))
 update_pose(delta,speed if actor.is_on_floor() else 0.0,reads_attack)
 for shadow in contact:
  shadow.visible=actor.is_on_floor()

func update_pose(delta: float, world_speed: float, in_windup: bool) -> void:
 ambient=fposmod(ambient+delta,TAU*8.0)
 var s:=world_speed/maxf(0.1,visual_scale)
 var target_blend:=smoothstep(0.08,0.68,s)
 gait=lerpf(gait,target_blend,1.0-exp(-delta*(12.0 if s>0.16 else 18.0)))
 anticipation=lerpf(anticipation,float(in_windup),1.0-exp(-delta*(8.0 if keeper else 12.0)))
 var stride:=clampf(s*(0.263 if keeper else 0.182),0.105,0.226 if keeper else 0.279)
 var cycle_distance:=stride*4.0
 if s>0.05: phase=fposmod(phase+s*delta*TAU/cycle_distance,TAU)
 # Lock planted sole height at ground. Only the swinging foot lifts.
 var bounce: float=sin(phase*2.0)*0.020*gait
 pelvis.position.y=hip_y+bounce
 pelvis.rotation.y=sin(phase)*0.069*gait
 if keeper:
  apron_front.rotation.x=0.11+absf(cos(phase))*gait*0.28
  apron_back.rotation.x=-0.08-absf(cos(phase))*gait*0.14
 chest.position.y=(1.015 if keeper else 0.970)+bounce+sin(ambient*2.35)*0.007*(1.0-gait)
 chest.rotation=Vector3((0.115 if keeper else 0.072)*gait-0.085*anticipation,-sin(phase)*0.109*gait,cos(phase)*0.024*gait)
 head.rotation=Vector3(-chest.rotation.x*0.52,0.052*sin(ambient*1.25)*(1.0-gait),0.028*sin(ambient*1.46)*(1.0-gait))
 knee_forward=0.0
 for i in range(2):
  var side: float=-1.0 if i==0 else 1.0
  var t:=phase+float(i)*PI
  var swing:=maxf(0.0,sin(t))
  # Move at near-linear speed from forward heel contact to rear toe-off.
  var step:=asin(clampf(cos(t),-1.0,1.0))/(PI*0.5)
  var lift:=pow(swing,1.45)*(0.107 if keeper else 0.113)*gait
  var z:=step*stride*gait
  var hip:=Vector3(side*width,hip_y+bounce,0)
  var foot:=Vector3(side*(width+0.013),lift,z)
  var ankle:=foot+Vector3(0,0.110 if keeper else 0.108,0.010)
  solve_leg(i,hip,ankle)
  shoes[i].position=foot
  contact[i].position=Vector3(foot.x,0.008,foot.z-0.047)
  var shade_size:=1.0+lift*1.6
  contact[i].scale=Vector3(1.13 if keeper else 0.83,shade_size,1.0)
  shoes[i].rotation.y=side*(0.114 if keeper else 0.078)
  shoulders[i].rotation=Vector3(cos(t)*0.37*gait+anticipation*(0.61 if keeper else 0.52)+sin(ambient*2.1)*0.021*(1.0-gait),0,side*(0.123 if keeper else 0.093))
  elbows[i].rotation.x=0.088+maxf(0.0,-cos(t))*0.24*gait+anticipation*0.31

 if apron_surface!=null:
  apron_surface.set_shader_parameter("apron_bend",0.018+maxf(0.0,knee_forward-0.09)*1.13)

func solve_leg(i: int, hip: Vector3, ankle: Vector3) -> void:
 var reach:=ankle-hip
 var distance:=clampf(reach.length(),0.05,leg_u+leg_l-0.005)
 var toward:=reach.normalized()
 var forward:=Vector3.FORWARD-toward*Vector3.FORWARD.dot(toward)
 var a: float=(leg_u*leg_u-leg_l*leg_l+distance*distance)/(2.0*distance)
 var b: float=sqrt(maxf(0.0,leg_u*leg_u-a*a))
 var knee:=hip+toward*a+forward.normalized()*b
 knee_forward=maxf(knee_forward,-knee.z)
 thighs[i].position=hip
 thighs[i].quaternion=Quaternion(Vector3.DOWN,(knee-hip).normalized())
 shins[i].position=knee
 shins[i].quaternion=Quaternion(Vector3.DOWN,(ankle-knee).normalized())
