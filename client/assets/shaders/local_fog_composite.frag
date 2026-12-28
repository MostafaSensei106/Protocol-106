uniform sampler2D input_color;
uniform sampler2D input_depth;
uniform sampler2D input_fog;
uniform PostFrameInfo { vec4 resolution; vec4 frame; } post_frame;
in vec2 v_uv;
out vec4 frag_color;
void main() {
  vec4 scene = texture(input_color,v_uv);
  float centerDepth = texture(input_depth,v_uv).r;
  vec2 size = max(floor(post_frame.resolution.xy * 0.5), vec2(1.0));
  vec2 pixel = v_uv*size-.5, base = floor(pixel), f = fract(pixel);
  vec4 fogValue = vec4(0); float total = 0.0;
  for (int y = 0; y < 2; y++) {
    for (int x = 0; x < 2; x++) {
      vec2 uv = clamp((base+vec2(float(x),float(y))+.5)/size, vec2(0),vec2(1));
      float depth = texture(input_depth,uv).r;
      float spatial = (x == 0 ? 1.0-f.x : f.x)*(y == 0 ? 1.0-f.y : f.y);
      float weight = spatial*exp(-abs(depth-centerDepth)/max(.08,abs(centerDepth)*.01));
      fogValue += texture(input_fog,uv)*weight; total += weight;
    }
  }
  fogValue = total > .00001 ? fogValue/total : vec4(0,0,0,1);
  frag_color = vec4(scene.rgb*fogValue.a+fogValue.rgb,scene.a);
}
