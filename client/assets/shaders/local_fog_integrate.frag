uniform sampler2D input_depth;
uniform sampler2D input_shadow;
uniform PostFrameInfo { vec4 resolution; vec4 frame; } post_frame;
uniform PostCameraInfo {
  vec4 projection; vec4 camera_right; vec4 camera_up; vec4 camera_forward; vec4 camera_position;
} cam;
uniform PostShadowInfo {
  mat4 light_space_matrix[4]; vec4 cascade_splits; vec4 light_direction;
  vec4 light_color; vec4 cascade_atlas;
} shadow;
uniform FogVolumeInfo {
  vec4 min_density[4]; vec4 max_g[4]; vec4 albedo[4]; vec4 params; vec4 clock;
} fog;
uniform FogLightInfo {
  vec4 position_range[4]; vec4 direction_outer[4]; vec4 color_inner[4];
  vec4 light_params[4]; mat4 shadow_matrix[4]; vec4 shadow_rect[4];
  vec4 sun_direction_count; vec4 sun_radiance;
} lights;
in vec2 v_uv;
out vec4 frag_color;

float fogHash(vec3 p) {
  p = fract(p * .1031); p += dot(p, p.yzx + 33.33);
  return fract((p.x + p.y) * p.z);
}
float fogNoise(vec3 p) {
  vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(fogHash(i), fogHash(i + vec3(1,0,0)), f.x),
                 mix(fogHash(i + vec3(0,1,0)), fogHash(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(fogHash(i + vec3(0,0,1)), fogHash(i + vec3(1,0,1)), f.x),
                 mix(fogHash(i + vec3(0,1,1)), fogHash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float phaseHG(float cosine, float g) {
  return (1.0 - g*g) / (12.5663706 * pow(max(1.0 + g*g - 2.0*g*cosine, .01), 1.5));
}
bool boxInterval(vec3 origin, vec3 direction, vec3 low, vec3 high, out vec2 interval) {
  vec3 safeDir = mix(direction, vec3(0.000001), lessThan(abs(direction), vec3(0.000001)));
  vec3 a = (low - origin) / safeDir, b = (high - origin) / safeDir;
  vec3 nearT = min(a,b), farT = max(a,b);
  interval = vec2(max(max(nearT.x, nearT.y), nearT.z), min(min(farT.x, farT.y), farT.z));
  return interval.y > max(interval.x, 0.0);
}
float sunVisibility(vec3 world) {
  for (int i = 0; i < 4; i++) {
    if (float(i) >= shadow.light_direction.w) break;
    vec4 clip = shadow.light_space_matrix[i] * vec4(world,1);
    vec3 p = clip.xyz / max(clip.w, 0.00001);
    if (abs(p.x) < 1.0 && abs(p.y) < 1.0 && p.z >= 0.0 && p.z <= 1.0) {
      float cols = max(shadow.cascade_atlas.z, 1.0);
      float row = floor(float(i) / cols);
      vec2 cell = vec2(float(i) - row*cols, row);
      vec2 uv = clamp(p.xy*.5+.5, vec2(.002), vec2(.998));
      uv.y = 1.0 - uv.y;
      float stored = texture(input_shadow, (cell + uv) * shadow.cascade_atlas.xy).r;
      return mix(1.0, step(p.z - .0015, stored), shadow.cascade_atlas.w);
    }
  }
  return 1.0;
}
vec3 spotRadiance(int i, vec3 world, vec3 ray, float g) {
  vec3 toLight = lights.position_range[i].xyz - world;
  float distanceToLight = length(toLight), range = lights.position_range[i].w;
  vec3 axis = toLight / max(distanceToLight, .001);
  float cone = smoothstep(lights.direction_outer[i].w, lights.color_inner[i].w,
                          dot(-axis, lights.direction_outer[i].xyz));
  float window = pow(clamp(1.0 - pow(distanceToLight / max(range, .01),4.0),0.0,1.0),2.0);
  vec4 clip = lights.shadow_matrix[i] * vec4(world,1);
  vec3 p = clip.xyz / max(clip.w, .00001);
  float visibility = 0.0;
  if (clip.w > 0.0 && abs(p.x) < 1.0 && abs(p.y) < 1.0 && p.z >= 0.0 && p.z <= 1.0) {
    vec2 uv = clamp(p.xy*.5+.5, vec2(.002), vec2(.998)); uv.y = 1.0 - uv.y;
    vec4 rect = lights.shadow_rect[i];
    visibility = step(p.z-.0015, texture(input_shadow, rect.xy + uv*rect.zw).r);
  }
  float radius = max(lights.light_params[i].y, .1);
  return lights.color_inner[i].rgb * lights.light_params[i].x * cone * window * visibility *
      phaseHG(dot(ray, axis), g) / max(distanceToLight*distanceToLight, radius*radius);
}
void main() {
  float depth = texture(input_depth, v_uv).r;
  if (depth <= 0.0) depth = cam.projection.w;
  vec2 ndc = vec2(v_uv.x*2.0-1.0, 1.0-v_uv.y*2.0);
  vec2 offset = vec2(cam.camera_right.w, cam.camera_up.w);
  float factor = mix(depth, 1.0, cam.camera_forward.w);
  vec3 view = vec3((ndc-offset)*cam.projection.xy*factor, depth);
  vec3 endWorld = cam.camera_position.xyz + cam.camera_right.xyz*view.x +
      cam.camera_up.xyz*view.y + cam.camera_forward.xyz*view.z;
  vec3 origin = cam.camera_position.xyz;
  if (cam.camera_forward.w > .5) origin = endWorld + cam.camera_forward.xyz*(cam.projection.z-view.z);
  vec3 ray = normalize(endWorld-origin);
  float maxT = min(length(endWorld-origin), fog.params.z);
  float firstT = maxT, lastT = 0.0;
  for (int i = 0; i < 4; i++) {
    if (float(i) >= fog.params.x) break;
    vec2 interval;
    if (boxInterval(origin,ray,fog.min_density[i].xyz,fog.max_g[i].xyz,interval)) {
      firstT = min(firstT,max(0.0,interval.x)); lastT = max(lastT,min(maxT,interval.y));
    }
  }
  if (lastT <= firstT) {
    frag_color = vec4(0,0,0,1);
  } else {
    float ds = (lastT-firstT) / max(fog.params.y,1.0);
    float jitter = fogHash(vec3(gl_FragCoord.xy, 17.0));
    vec3 scatter = vec3(0); float transmission = 1.0;
    for (int stepIndex = 0; stepIndex < 36; stepIndex++) {
      if (float(stepIndex) >= fog.params.y || transmission < .015) break;
      float t = firstT + (float(stepIndex)+jitter)*ds;
      vec3 p = origin + ray*t;
      float density = 0.0, g = 0.0; vec3 albedo = vec3(0);
      for (int i = 0; i < 4; i++) {
        if (float(i) >= fog.params.x) break;
        vec3 center = (fog.min_density[i].xyz + fog.max_g[i].xyz)*.5;
        vec3 extent = (fog.max_g[i].xyz - fog.min_density[i].xyz)*.5;
        vec3 local = abs(p-center)/extent;
        float edge = 1.0-smoothstep(.8,1.0,max(max(local.x,local.y),local.z));
        float localDensity = fog.min_density[i].w*edge;
        localDensity *= .75 + .25*fogNoise(p*.22 + vec3(fog.clock.x*.025,0,0));
        density += localDensity; albedo += fog.albedo[i].rgb*localDensity; g += fog.max_g[i].w*localDensity;
      }
      if (density <= .000001) continue;
      albedo /= density; g /= density; density = min(density,.025);
      vec3 incoming = lights.sun_radiance.rgb * phaseHG(dot(ray,lights.sun_direction_count.xyz),g) * sunVisibility(p);
      for (int i = 0; i < 4; i++) {
        if (float(i) >= lights.sun_direction_count.w) break;
        incoming += spotRadiance(i,p,ray,g);
      }
      float extinction = 1.0-exp(-density*ds);
      scatter += transmission * extinction * incoming * albedo;
      transmission *= 1.0-extinction;
    }
    frag_color = vec4(scatter,transmission);
  }
}
