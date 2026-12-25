class_name Mats
extends RefCounted
## The materials of the 3D world. Patterns such as planks, tiles and carpet
## are computed in the shaders, so the game needs no picture files.

const COMMON := "
// at the edge of a thin triangle values are guessed beyond its corners:
// a colour just below zero makes pow() fail, and the glow spreads that into a white blob
vec3 lin(vec3 c) { return pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
"
static var _made := {}

static func _shader(name: String, code: String) -> ShaderMaterial:
	if not _made.has(name):
		var s := Shader.new()
		s.code = code.replace("//COMMON", COMMON)
		var m := ShaderMaterial.new()
		m.shader = s
		_made[name] = m
	return _made[name]

static func all() -> Dictionary:
	return {"solid": solid(), "screen": screen(), "led": led(), "glass": glass(), "wall": wall(), "floor": ground_floor(), "sign": solid()}

## Vertex colours with their own roughness, metal and light.
static func solid() -> ShaderMaterial:
	return _shader("solid", "shader_type spatial;
//COMMON
void fragment() {
	vec3 c = lin(COLOR.rgb);
	ALBEDO = c;
	ROUGHNESS = clamp(UV.x, 0.05, 1.0);
	METALLIC = clamp(UV.y, 0.0, 1.0);
	EMISSION = c * clamp(UV2.x, 0.0, 8.0);
}")

## Computer screens: lines of work that move while somebody sits there. Custom data: on, seed, kind.
static func screen() -> ShaderMaterial:
	return _shader("screen", "shader_type spatial;
//COMMON
varying vec4 state;
void vertex() { state = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = UV;
	float on = clamp(state.x + COLOR.a - 1.0, 0.0, 1.0);
	float seed = state.y * 37.0;
	float t = floor(TIME * 1.2 + seed);
	vec3 back = vec3(0.012, 0.022, 0.045);
	vec3 c = back;
	float kind = fract(seed * 0.37);
	if (kind < 0.6) { // text
		vec2 g = vec2(p.x * 26.0, p.y * 14.0);
		float row = floor(g.y) + t;
		float ind = floor(hash(vec2(row, seed)) * 4.0) * 1.5;
		float len = ind + 4.0 + hash(vec2(row, seed + 3.0)) * 16.0;
		float word = step(0.24, hash(vec2(floor(g.x * 0.7), row)));
		float line = step(0.3, fract(g.y)) * step(fract(g.y), 0.78);
		vec3 ink = mix(vec3(0.35, 0.62, 0.95), vec3(0.98, 0.52, 0.18), step(0.7, hash(vec2(row, 7.0))));
		ink = mix(ink, vec3(0.45, 0.85, 0.6), step(0.85, hash(vec2(row, 11.0))));
		c = mix(back, ink, line * word * step(ind, g.x) * step(g.x, len));
	} else { // charts
		float h = 0.25 + 0.5 * noise(vec2(p.x * 7.0 + TIME * 0.25, seed));
		float y = 1.0 - p.y;
		c = mix(back, vec3(0.98, 0.42, 0.08) * 0.35, step(y, h) * 0.6);
		c = mix(c, vec3(1.0, 0.5, 0.12), smoothstep(0.03, 0.0, abs(y - h)));
		c += vec3(0.05, 0.08, 0.12) * step(0.96, fract(p.y * 5.0));
	}
	ALBEDO = vec3(0.01);
	ROUGHNESS = 0.18;
	EMISSION = c * on * 1.5;
}")

## Lights of a rack. Custom data: how full (0..1), seed, what it does (0 idle, 0.5 hosting, 1 training).
static func led() -> ShaderMaterial:
	return _shader("led", "shader_type spatial;
//COMMON
varying vec4 state;
void vertex() { state = INSTANCE_CUSTOM; }
void fragment() {
	vec2 g = vec2(UV.x * 9.0, UV.y * 12.0);
	float row = floor(g.y);
	float has = step(row + 0.5, state.x * 12.0);
	float blink = step(0.25, hash(vec2(floor(g.x) + row * 9.0, floor(TIME * (2.0 + 3.0 * hash(vec2(row, state.y)))) + state.y * 50.0)));
	float dot_ = step(0.18, fract(g.x)) * step(fract(g.x), 0.72) * step(0.36, fract(g.y)) * step(fract(g.y), 0.64);
	vec3 c = mix(vec3(0.1, 0.55, 1.0), vec3(1.0, 0.42, 0.06), step(0.75, state.z));
	c = mix(vec3(0.15, 0.7, 0.45), c, step(0.25, state.z));
	float bar = step(0.42, fract(g.y)) * step(fract(g.y), 0.56);
	ALBEDO = mix(vec3(0.016, 0.02, 0.028), vec3(0.035, 0.042, 0.055), has * step(0.12, fract(g.y)) * step(fract(g.y), 0.88));
	ROUGHNESS = 0.45;
	METALLIC = 0.5;
	EMISSION = c * has * (dot_ * blink * 3.2 + bar * 0.25);
}")

static func glass() -> StandardMaterial3D:
	if not _made.has("glass"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.72, 0.87, 0.93, 0.2)
		m.roughness = 0.06
		m.metallic_specular = 0.7
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_made["glass"] = m
	return _made.glass

## Painted walls inside (alpha 1) and cladding outside (alpha 0). A skirting runs along the floor.
static func wall() -> ShaderMaterial:
	return _shader("wall", "shader_type spatial;
//COMMON
varying vec3 world;
varying vec3 side;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; side = NORMAL; }
void fragment() {
	vec3 c = lin(COLOR.rgb);
	float along = abs(side.x) > 0.5 ? world.z : world.x;
	float flat_ = step(abs(side.y), 0.5);
	if (COLOR.a > 0.5) {
		c *= 0.97 + 0.05 * noise(vec2(along, world.y) * 9.0);
		c = mix(c, c * 0.62 + vec3(0.012), step(world.y, 0.95) * flat_ * 0.45);
		c = mix(c, vec3(0.72, 0.73, 0.74), step(abs(world.y - 0.96), 0.022) * flat_ * 0.55);
		c = mix(c, vec3(0.05, 0.055, 0.065), step(world.y, 0.09) * flat_);
		ROUGHNESS = 0.85;
	} else {
		float row = floor(world.y / 0.3);
		float seam = step(0.955, fract(world.y / 0.3)) + step(0.985, fract(along / 1.2 + 0.5 * mod(row, 2.0)));
		c *= 0.92 + 0.16 * hash(vec2(floor(along / 1.2 + 0.5 * mod(row, 2.0)), row));
		c = mix(c, c * 0.45, clamp(seam, 0.0, 1.0) * flat_ * clamp(1.3 - fwidth(world.y) * 26.0, 0.12, 1.0));
		ROUGHNESS = 0.8;
	}
	ALBEDO = c;
}")

## Floors: the pattern is chosen by UV2.x: 0 carpet, 1 stone, 2 wood, 3 tiles, 4 concrete.
static func ground_floor() -> ShaderMaterial:
	return _shader("floor", "shader_type spatial;
//COMMON
varying vec3 world;
varying float kind;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = UV2.x; }
void fragment() {
	vec2 p = world.xz;
	vec3 c = lin(COLOR.rgb);
	float r = 0.9;
	float near = clamp(1.3 - length(fwidth(p)) * 16.0, 0.1, 1.0); // fine lines fade before they flicker
	if (kind < 0.5) {
		vec2 i = floor(p);
		float weave = mod(i.x + i.y, 2.0) < 1.0 ? sin(p.x * 130.0) : sin(p.y * 130.0);
		c *= 0.93 + 0.08 * hash(i) + 0.035 * weave + 0.07 * noise(p * 40.0);
		r = 0.97;
	} else if (kind < 1.5) {
		vec2 g = p / 0.5;
		vec2 f = fract(g);
		float gap = step(f.x, 0.035) + step(f.y, 0.035);
		c *= 0.86 + 0.2 * hash(floor(g)) + 0.1 * noise(p * 7.0);
		c = mix(c, c * 0.5, clamp(gap, 0.0, 1.0) * near);
		r = 0.55;
	} else if (kind < 2.5) {
		float row = floor(p.y / 0.18);
		float x = p.x / 1.5 + hash(vec2(row, 3.0));
		float gap = step(fract(p.y / 0.18), 0.05) + step(fract(x), 0.008);
		c *= 0.8 + 0.28 * hash(vec2(floor(x), row)) + 0.12 * noise(vec2(p.x * 3.0, p.y * 55.0));
		c = mix(c, c * 0.45, clamp(gap, 0.0, 1.0) * near);
		r = 0.42;
	} else if (kind < 3.5) {
		vec2 f = fract(p / 0.333);
		float gap = step(f.x, 0.03) + step(f.y, 0.03);
		c *= 0.95 + 0.07 * hash(floor(p / 0.333));
		c = mix(c, c * 0.6, clamp(gap, 0.0, 1.0) * near);
		r = 0.3;
	} else {
		c *= 0.8 + 0.16 * noise(p * 1.3) + 0.12 * noise(p * 11.0) + 0.05 * hash(floor(p * 90.0));
		c = mix(c, c * 0.7, step(fract(p.x / 3.0), 0.006) + step(fract(p.y / 3.0), 0.006));
		r = 0.75;
	}
	ALBEDO = c;
	ROUGHNESS = r;
}")

## Grass, with the company's own land a little better kept.
## The land, in the colours of its season or of a special place: two tones, and how much its grain shows.
const LAND := {
	"": [[0.30, 0.42, 0.24], [0.42, 0.53, 0.30], 0.22], "spring": [[0.33, 0.47, 0.25], [0.47, 0.60, 0.33], 0.22], "autumn": [[0.39, 0.40, 0.23], [0.55, 0.50, 0.28], 0.24],
	"white": [[0.80, 0.85, 0.90], [0.94, 0.96, 0.98], 0.07], "snow": [[0.80, 0.86, 0.92], [0.95, 0.97, 0.99], 0.07], "sand": [[0.74, 0.60, 0.40], [0.87, 0.74, 0.52], 0.12],
	"sea": [[0.17, 0.32, 0.36], [0.30, 0.45, 0.45], 0.16], "mine": [[0.30, 0.27, 0.25], [0.42, 0.38, 0.35], 0.26], "moon": [[0.40, 0.40, 0.41], [0.56, 0.55, 0.54], 0.2],
}

static func grass(kind := "") -> ShaderMaterial:
	var x: Array = LAND.get(kind, LAND[""])
	return _shader("grass" + kind, "shader_type spatial;
//COMMON
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz;
	float n = noise(p * 0.12) * 0.5 + noise(p * 0.7) * 0.3 + noise(p * 6.0) * 0.2;
	vec3 c = mix(lin(vec3(DARK)), lin(vec3(LIGHT)), n);
	c *= 1.0 - GRAIN * 0.6 + GRAIN * noise(p * vec2(34.0, 30.0)) + GRAIN * 0.22 * sin(p.x * 1.6);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.95;
}".replace("DARK", "%f, %f, %f" % x[0]).replace("LIGHT", "%f, %f, %f" % x[1]).replace("GRAIN", "%f" % x[2]))

## Our planet, seen from outside: seas, land, ice, and clouds that drift.
static func earth() -> ShaderMaterial:
	return _shader("earth", "shader_type spatial;
//COMMON
varying vec3 n;
float three(vec3 p) { return (noise(p.xy + 3.7) + noise(p.yz + 9.1) + noise(p.zx + 17.3)) / 3.0; }
void vertex() { n = normalize(VERTEX); }
void fragment() {
	float land = three(n * 5.0) * 0.5 + three(n * 12.0) * 0.32 + three(n * 34.0) * 0.18;
	float cloud = three(n * 8.0 + vec3(TIME * 0.006, 5.0, 0.0)) * 0.42 + three(n * 21.0 + vec3(TIME * 0.009, 0.0, 2.0)) * 0.34 + three(n * 62.0) * 0.24;
	vec3 ground = mix(vec3(0.20, 0.36, 0.16), vec3(0.62, 0.52, 0.33), smoothstep(0.42, 0.62, three(n * 5.0 + 20.0)));
	vec3 c = mix(mix(vec3(0.03, 0.13, 0.34), vec3(0.05, 0.28, 0.46), smoothstep(0.44, 0.5, land)), ground, smoothstep(0.505, 0.525, land));
	c = mix(c, vec3(0.93, 0.96, 0.99), smoothstep(0.80, 0.88, abs(n.y) + land * 0.12));
	c = mix(c, vec3(0.97), smoothstep(0.52, 0.68, cloud) * 0.85);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = lin(c);
	EMISSION = lin(c) * 0.16 + vec3(0.12, 0.36, 0.85) * rim * 0.9;
	ROUGHNESS = 0.8;
}")

## Brown water that lies over everything after days of rain.
static func flood() -> ShaderMaterial:
	return _shader("flood", "shader_type spatial;
render_mode cull_disabled;
//COMMON
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = at.xz;
	float a = noise(p * 0.5 + vec2(TIME * 0.22, TIME * 0.05)) * 0.6 + noise(p * 1.7 - vec2(TIME * 0.35, TIME * 0.12)) * 0.4;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(vec3(0.30, 0.27, 0.20), vec3(0.44, 0.42, 0.34), a);
	c = mix(c, vec3(0.62, 0.64, 0.62), smoothstep(0.74, 0.9, a) * 0.3 + rim * 0.35);
	ALBEDO = lin(c);
	ALPHA = 0.88;
	ROUGHNESS = 0.12 + a * 0.2;
	SPECULAR = 0.7;
}")

## Lines of the building grid, and which land belongs to the company.
static func grid() -> ShaderMaterial:
	return _shader("grid", "shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 f = abs(fract(world.xz + 0.5) - 0.5);
	vec2 w = fwidth(world.xz) * 1.1;
	float line = 1.0 - min(smoothstep(0.0, w.x, f.x), smoothstep(0.0, w.y, f.y));
	vec2 g = abs(fract(world.xz / 5.0 + 0.5) - 0.5) * 5.0;
	float bold = 1.0 - min(smoothstep(0.0, w.x * 1.6, g.x), smoothstep(0.0, w.y * 1.6, g.y));
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (0.10 + 0.42 * line + 0.4 * bold);
}")

## A coloured film for previews: green where something fits, red where it doesn't.
static func film(color: Color) -> StandardMaterial3D:
	var key := "film" + color.to_html()
	if not _made.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = color
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_receive_shadows = true
		_made[key] = m
	return _made[key]

## People: one mesh whose limbs the shader turns. UV2.y names the limb, UV.x the garment.
static func person() -> ShaderMaterial:
	return _shader("person", "shader_type spatial;
//COMMON
instance uniform vec4 skin : source_color = vec4(0.85, 0.65, 0.5, 1.0);
instance uniform vec4 hair : source_color = vec4(0.2, 0.15, 0.1, 1.0);
instance uniform vec4 shirt : source_color = vec4(0.3, 0.45, 0.7, 1.0);
instance uniform vec4 legs_color : source_color = vec4(0.15, 0.17, 0.22, 1.0);
instance uniform vec4 legs = vec4(0.0); // hip and knee, left and right
instance uniform vec4 arms = vec4(0.0); // shoulder and elbow, left and right
instance uniform vec4 body = vec4(0.0); // lean, head turn, head nod, arms outwards
vec3 bend(vec3 p, vec3 pivot, float a) { p -= pivot; float s = sin(a), c = cos(a); return pivot + vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c); }
vec3 spin(vec3 p, vec3 pivot, float a) { p -= pivot; float s = sin(a), c = cos(a); return pivot + vec3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c); }
vec3 tilt(vec3 p, vec3 pivot, float a) { p -= pivot; float s = sin(a), c = cos(a); return pivot + vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z); }
vec3 pose(vec3 p, float limb, bool dir) {
	vec3 o = dir ? vec3(0.0) : vec3(1.0);
	float sd = (limb > 1.5 && limb < 3.5) || (limb > 5.5 && limb < 7.5) ? -1.0 : 1.0;
	bool left = sd < 0.0;
	if (limb > 5.5) {
		vec3 hip = vec3(0.095 * sd, 0.93, 0.0) * o;
		vec3 knee = vec3(0.095 * sd, 0.5, 0.01) * o;
		float h = left ? legs.x : legs.z;
		float k = left ? legs.y : legs.w;
		if (limb > 6.5 && limb < 7.5 || limb > 8.5) p = bend(p, knee, k);
		return bend(p, hip, -h);
	}
	vec3 waist = vec3(0.0, 0.98, 0.0) * o;
	if (limb > 1.5) {
		vec3 sh = vec3(0.215 * sd, 1.42, 0.0) * o;
		vec3 el = vec3(0.235 * sd, 1.14, 0.0) * o;
		float s = left ? arms.x : arms.z;
		float e = left ? arms.y : arms.w;
		if (limb > 2.5 && limb < 3.5 || limb > 4.5) p = bend(p, el, -e);
		p = bend(p, sh, -s);
		p = tilt(p, sh, body.w * sd);
	} else if (limb > 0.5) {
		vec3 neck = vec3(0.0, 1.5, 0.0) * o;
		p = bend(p, neck, body.z);
		p = spin(p, neck, body.y);
	}
	return bend(p, waist, body.x);
}
varying float cloth;
void vertex() {
	cloth = UV.x;
	VERTEX = pose(VERTEX, UV2.y, false);
	NORMAL = normalize(pose(NORMAL, UV2.y, true));
}
void fragment() {
	vec3 c = lin(COLOR.rgb);
	if (cloth < 0.5) c = skin.rgb;
	else if (cloth < 1.5) c = hair.rgb;
	else if (cloth < 2.5) c = shirt.rgb;
	else if (cloth < 3.5) c = legs_color.rgb;
	ALBEDO = c;
	ROUGHNESS = cloth < 0.5 ? 0.6 : 0.85;
}")
