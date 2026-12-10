shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform vec3 lamp_position;
uniform vec3 lamp_forward = vec3(0.,0.,-1.);
uniform float lamp_inner = .978;
uniform float lamp_outer = .840;

varying float strength;
varying float seed;

void vertex() {
 seed = INSTANCE_CUSTOM.r;
 float speed = mix(.62,1.14,INSTANCE_CUSTOM.g);
 float tick = TIME * speed + seed * 31.7;
 vec3 anchor = MODEL_MATRIX[3].xyz;
 anchor += vec3(.020*sin(tick*.61),.027*sin(tick*.46+seed*3.),.020*cos(tick*.49));
 vec3 ray = anchor-lamp_position;
 float dist = length(ray);
 float angle = dot(ray/max(dist,.001),lamp_forward);
 strength = smoothstep(lamp_outer,lamp_inner,angle)
         * smoothstep(.16,.42,dist) * (1.-smoothstep(2.9,4.1,dist))
         * mix(.79,1.,INSTANCE_CUSTOM.b);
 vec3 view_origin = (VIEW_MATRIX*vec4(anchor,1.)).xyz;
 float radius = mix(.0028,.0068,INSTANCE_CUSTOM.a);
 VERTEX = view_origin + vec3(VERTEX.xy*radius,0.);
}

void fragment() {
 float r = length((UV-.5)*2.);
 ALBEDO = mix(vec3(.48,.44,.37),vec3(.66,.62,.54),seed);
 ALPHA = strength * .64 * (1.-smoothstep(.10,.91,r));
}
