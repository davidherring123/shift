shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.160784,0.176471,0.152941,1.0);
varying vec3 world_point;
void vertex(){world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world_point.xz; float t=TIME*0.52;
 float bend=sin(p.x*.83+p.y*.43-t*.3);
 float a=cos(p.y*3.4+p.x*.38+bend*3.6+t);
 float b=cos(p.y*7.9-p.x*.72+sin(p.x*1.13+p.y*.34+t)*3.2-t*1.35);
 float c=cos(p.y*14.1+p.x*1.2+t*1.68);
 float fade=1.0-smoothstep(24.,82.,length(VERTEX));
 vec3 n=normalize(vec3(.012*b+.014*bend,1.,.048*a+.023*b+.009*c*fade));
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
 float bank=smoothstep(.12,.87,abs(normalize(world_point-CAMERA_POSITION_WORLD).x)+.12*a+.065*b);
 float streak=.5+.5*sin(p.x*.29+p.y*.09+b*.65);
 ALBEDO=deep.rgb*.48; ROUGHNESS=.44+.05*b; METALLIC=.025; SPECULAR=.13;
 vec3 ray=reflect(normalize(world_point-CAMERA_POSITION_WORLD),n);
 float hit=clamp((22.0*sign(ray.x)-p.x)/(sign(ray.x)*max(abs(ray.x),.015)+.0001),0.,140.);
 vec3 face=world_point+ray*hit;
 float lamp=exp(-abs(face.z+18.)*.047-abs(face.y-59.)*.086);
 float ledge=.48+.52*smoothstep(-.6,.7,sin(face.y*.65+face.z*.17));
 EMISSION=vec3(.12,.091,.052)*lamp*ledge*bank*(.35+.65*streak)+deep.rgb*.024;
}