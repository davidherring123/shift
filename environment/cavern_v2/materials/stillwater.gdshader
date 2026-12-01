shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.160784,0.176471,0.152941,1.0);
uniform float swell_height : hint_range(0.0, 0.6) = 0.38;
// Colour of the broken reflection of the rim lights on the water.
uniform vec3 glint : source_color = vec3(0.17, 0.135, 0.083);
varying vec3 world_point;
varying vec2 swell_slope;

float hash_cell(vec2 cell) {
	vec3 q = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float patch_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1, 0)), f.x),
			mix(hash_cell(cell + vec2(0, 1)), hash_cell(cell + vec2(1)), f.x), f.y);
}

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 k1 = vec2(0.11, 0.08), k2 = vec2(-0.08, 0.19), k3 = vec2(0.18, -0.03);
	vec3 phase = vec3(dot(k1, p), dot(k2, p), dot(k3, p)) + TIME * vec3(0.42, -0.53, 0.31);
	vec3 weights = swell_height * vec3(0.50, 0.32, 0.18);
	VERTEX.y += dot(weights, sin(phase));
	vec3 slope = weights * cos(phase);
	swell_slope = k1 * slope.x + k2 * slope.y + k3 * slope.z;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment(){
 vec2 p=world_point.xz; float t=TIME*0.52;
  float current = patch_noise(p * 0.057 + vec2(t * 0.024, 0.0));
  float chop = smoothstep(0.19, 0.82, patch_noise(p * 0.091 - vec2(0.0, t * 0.037)));
  float eddy = patch_noise(p * vec2(0.34, 0.21) + vec2(0.0, t * 0.08));
  float phase_a = dot(p, vec2(0.71, 2.13)) + 14.0 * current + 6.0 * eddy + t;
  float phase_b = dot(p, vec2(-4.31, 1.87)) + 19.0 * current - 3.0 * eddy - t * 1.37;
  float a = cos(phase_a) * (1.0 - smoothstep(0.8, 3.0, fwidth(phase_a)));
  float b = cos(phase_b) * (1.0 - smoothstep(0.8, 3.0, fwidth(phase_b)));
  vec2 slope = swell_slope + mix(0.012, 0.083, chop) * a * vec2(0.32, 0.95)
          + 0.041 * chop * b * vec2(-0.92, 0.40);
  vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
  float streak = clamp(current + 0.25 * chop * a, 0.0, 1.0);
  ALBEDO=deep.rgb*.48; ROUGHNESS=mix(.34,.50,chop); METALLIC=.025; SPECULAR=.13;
 vec3 ray=reflect(normalize(world_point-CAMERA_POSITION_WORLD),n);
  // Project onto the approximate waterline ring to pick up the three near rakes.
  vec2 heading=normalize(ray.xz+vec2(.0001));
  float along=dot(p,heading);
   float hit=(sqrt(max(along*along+124.*124.-dot(p,p),0.))-along)/max(length(ray.xz),.015);
 vec3 face=world_point+ray*hit;
   float reach=min(length(face.xz-vec2(-106.,-52.)),min(length(face.xz-vec2(112.,-50.)),length(face.xz-vec2(-42.,-116.))));
   float lamp=exp(-reach*.0325-abs(face.y-12.94331)*.043);
  float ledge=.48+.52*smoothstep(-.6,.7,sin(face.y*.65+dot(face.xz,vec2(.12,.17))));
   EMISSION=glint*lamp*ledge*(.35+.65*streak)+deep.rgb*(.19+.025*chop*(a+b));
}
