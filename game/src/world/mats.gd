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
float fbm(vec2 p) { return noise(p) * 0.5 + noise(p * 2.03 + 7.1) * 0.28 + noise(p * 4.1 + 3.3) * 0.22; }
// how a surface leans that is h metres higher here than beside it; v is where it lies before the camera
vec3 raise(vec3 n, vec3 v, float h) {
	vec3 px = dFdx(v), py = dFdy(v);
	vec3 a = cross(py, n), b = cross(n, px);
	float d = dot(px, a);
	return normalize(abs(d) * n - sign(d) * (dFdx(h) * a + dFdy(h) * b) + n * 1e-9);
}
// 1 in the joint between two tiles, 0 on them; f: place in the tile from 0 to 1, w: half the joint, s: a pixel in the same measure
float joint(vec2 f, vec2 w, vec2 s) { vec2 d = min(f, 1.0 - f); vec2 g = clamp((w - d) / s + 0.5, 0.0, 1.0) * clamp(2.6 * w / s, 0.0, 1.0); return max(g.x, g.y); }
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
	return {"solid": solid(), "screen": screen(), "led": led(), "glass": glass(), "wall": wall(), "floor": ground_floor(), "sign": solid(), "leaf": leaf(), "facade": facade()}

## Vertex colours with their own roughness, metal and light. UV2.y names the stuff: 0 smooth, 1 to 3 wood
## with its grain along x, y or z, 4 cloth, 5 brushed metal: see Mold.
static func solid() -> ShaderMaterial:
	return _shader("solid", "shader_type spatial;
//COMMON
varying vec3 spot;
varying flat float stuff;
void vertex() { spot = VERTEX; stuff = UV2.y; }
void fragment() {
	vec3 c = lin(COLOR.rgb);
	float r = clamp(UV.x, 0.05, 1.0);
	float near = clamp(1.3 - length(fwidth(spot)) * 34.0, 0.0, 1.0); // fine grain fades before it flickers
	if (stuff > 0.5 && near > 0.0) {
		if (stuff < 3.5) {
			vec2 g = stuff < 1.5 ? vec2(spot.x, spot.y + spot.z * 1.3) : stuff < 2.5 ? vec2(spot.y, spot.x + spot.z * 1.3) : vec2(spot.z, spot.x + spot.y * 1.3);
			float ring = fbm(vec2(g.x * 1.1, g.y * 15.0));
			float line = noise(vec2(g.x * 5.0, g.y * 140.0));
			c *= mix(1.0, 0.70 + 0.46 * ring + 0.14 * line, near);
			r = clamp(r + (line - 0.5) * 0.2 * near, 0.05, 1.0);
		} else if (stuff < 4.5) {
			vec2 q = vec2(spot.x + spot.z * 0.7, spot.y + spot.z * 0.7);
			c *= 1.0 + near * (0.30 * (noise(q * 260.0) - 0.5) + 0.16 * (noise(q * 7.0) - 0.5));
		} else {
			r = clamp(r + near * 0.24 * (noise(vec2((spot.x + spot.z) * 6.0, spot.y * 260.0)) - 0.5), 0.05, 1.0);
		}
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = clamp(UV.y, 0.0, 1.0);
	EMISSION = c * clamp(UV2.x, 0.0, 8.0);
}")

static var _tuft: ImageTexture

## A handful of leaves (left half) and of needles (right half), drawn when they are first needed.
static func _foliage() -> ImageTexture:
	if _tuft != null:
		return _tuft
	var im := Image.create(256, 128, true, Image.FORMAT_LA8)
	im.fill(Color(0.6, 0.6, 0.6, 0.0))
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for k in 46: # leaves
		var a := r.randf() * TAU
		var mid := Vector2(64, 64) + Vector2(cos(a), sin(a)) * sqrt(r.randf()) * 48.0
		var way := Vector2.from_angle(a + r.randf_range(-0.9, 0.9))
		var long := r.randf_range(11.0, 16.0)
		var tone := r.randf_range(0.62, 1.0)
		for y in range(maxi(0, int(mid.y - long)), mini(127, int(mid.y + long)) + 1):
			for x in range(maxi(0, int(mid.x - long)), mini(127, int(mid.x + long)) + 1):
				var d := Vector2(x, y) - mid
				var u := d.dot(way) / long
				var v := d.dot(way.orthogonal()) / (long * 0.46)
				var edge := 1.0 - u * u - absf(v) * (1.0 + 0.35 * u)
				if edge > 0.0:
					var t := tone * (0.84 if absf(v) < 0.1 else 1.0) * (0.86 + 0.14 * edge)
					im.set_pixel(x, y, Color(t, t, t, minf(1.0, edge * 6.0)))
	for k in 230: # needles on twigs that run outwards
		var from := Vector2(192 + r.randf_range(-6, 6), 120)
		var twig := from.lerp(Vector2(192 + ((k % 7) - 3) * 17.0, r.randf_range(4, 22) + absf((k % 7) - 3) * 9.0), sqrt(r.randf()))
		var to := twig + Vector2.from_angle(-PI / 2.0 + r.randf_range(-1.25, 1.25)) * r.randf_range(9.0, 17.0)
		var tone := r.randf_range(0.55, 1.0)
		for q in 18:
			var at := twig.lerp(to, q / 17.0)
			for o in [Vector2i(0, 0), Vector2i(1, 0)]:
				var x := clampi(int(at.x) + o.x, 129, 254)
				im.set_pixel(x, clampi(int(at.y), 1, 126), Color(tone, tone, tone, 1.0))
	im.generate_mipmaps()
	_tuft = ImageTexture.create_from_image(im)
	return _tuft

## Leaves of trees, bushes and plants. UV2.x: 0 a whole leaf, 1 a card with many leaves, 2 with needles.
## The alpha of the colour says how firmly it holds: what is below 1 sways in the wind.
static func leaf() -> ShaderMaterial:
	var fresh := not _made.has("leaf")
	var m := _shader("leaf", "shader_type spatial;
render_mode cull_disabled;
//COMMON
uniform sampler2D cards : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 round_;
varying flat float kind;
varying float tone;
void vertex() {
	kind = UV2.x;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float loose = 1.0 - COLOR.a;
	float t = TIME * 1.1 + at.x * 0.31 + at.z * 0.23;
	VERTEX += vec3(sin(t) + 0.45 * sin(t * 2.7 + VERTEX.y * 1.7), 0.25 * sin(t * 1.9 + VERTEX.x * 2.0), cos(t * 0.8) + 0.4 * sin(t * 3.1 + VERTEX.x)) * loose * 0.11;
	round_ = (MODELVIEW_NORMAL_MATRIX * NORMAL);
	tone = 0.9 + 0.2 * hash(at.xz);
}
void fragment() {
	vec3 c = lin(COLOR.rgb) * tone;
	if (kind > 0.5) {
		vec4 t = texture(cards, vec2(UV.x * 0.5 + (kind > 1.5 ? 0.5 : 0.0), UV.y));
		float mip = max(0.0, log2(max(length(dFdx(UV)), length(dFdy(UV))) * 128.0));
		ALPHA = clamp(t.a * (1.0 + mip * 0.35), 0.0, 1.0);
		ALPHA_SCISSOR_THRESHOLD = 0.42;
		ALPHA_ANTIALIASING_EDGE = 0.3;
		ALPHA_TEXTURE_COORDINATE = UV * 128.0;
		c *= 0.35 + 0.95 * t.r;
	}
	NORMAL = normalize(round_) * (kind < 0.5 && dot(round_, VIEW) < 0.0 ? -1.0 : 1.0);
	ALBEDO = c;
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.7;
}")
	if fresh:
		m.set_shader_parameter("cards", _foliage())
	return m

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

## The front of a rack: units with bays, handles and small lights. Custom data: how full (0..1), seed, what it does (0 idle, 0.5 hosting, 1 training).
static func led() -> ShaderMaterial:
	return _shader("led", "shader_type spatial;
//COMMON
varying vec4 state;
void vertex() { state = INSTANCE_CUSTOM; }
void fragment() {
	vec2 g = vec2(UV.x, UV.y * 12.0);
	float row = floor(g.y);
	vec2 p = vec2(UV.x, fract(g.y));
	float far_ = clamp(1.3 - length(fwidth(g)) * 5.0, 0.0, 1.0);
	float has = step(row + 0.5, state.x * 12.0);
	float body = step(0.06, p.y) * step(p.y, 0.94);
	vec3 metal = mix(vec3(0.012, 0.014, 0.019), vec3(0.055, 0.062, 0.075), has * body);
	float bay = p.x * 8.0;
	float slot = step(0.14, p.x) * step(p.x, 0.86) * step(0.2, p.y) * step(p.y, 0.62);
	float edge = max(step(fract(bay), 0.07), step(0.93, fract(bay)));
	metal = mix(metal, mix(vec3(0.016, 0.018, 0.023), vec3(0.10, 0.11, 0.13), edge), has * slot * far_);
	float mesh_ = step(0.5, fract(p.x * 84.0)) * step(0.5, fract(p.y * 9.0));
	metal *= 1.0 - 0.45 * mesh_ * slot * (1.0 - edge) * far_ * has;
	float grip = max(step(abs(p.x - 0.045), 0.014), step(abs(p.x - 0.955), 0.014)) * step(0.18, p.y) * step(p.y, 0.82);
	metal = mix(metal, vec3(0.22, 0.24, 0.27), grip * has);
	vec3 c = mix(vec3(0.10, 0.50, 1.0), vec3(1.0, 0.36, 0.05), step(0.75, state.z));
	c = mix(vec3(0.12, 0.75, 0.42), c, step(0.25, state.z));
	float q = p.x * 24.0;
	float i = floor(q);
	float blink = step(0.3, hash(vec2(i + row * 9.0, floor(TIME * (2.0 + 4.0 * hash(vec2(row + i, state.y)))) + state.y * 50.0)));
	float lamp = step(0.14, p.x) * step(p.x, 0.86) * step(0.2, fract(q)) * step(fract(q), 0.8) * step(0.66, p.y) * step(p.y, 0.88);
	float on = lamp * blink * step(0.18, hash(vec2(i, row + state.y * 9.0)));
	vec3 tint = mix(c, vec3(0.15, 0.9, 0.5), step(0.86, hash(vec2(i + 5.0, row))));
	float bar = step(0.90, p.y) * step(p.y, 0.95) * step(0.1, p.x) * step(p.x, 0.9);
	ALBEDO = metal;
	ROUGHNESS = 0.42;
	METALLIC = 0.6;
	EMISSION = has * (tint * on * 2.6 + c * bar * 0.9);
}")

## Window panes: clear from the front, a mirror of the sky from the side.
static func glass() -> ShaderMaterial:
	return _shader("glass", "shader_type spatial;
render_mode cull_disabled, depth_draw_never;
void fragment() {
	float side = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	ALBEDO = vec3(0.20, 0.32, 0.37);
	ALPHA = mix(0.20, 0.78, side);
	ROUGHNESS = 0.05;
	METALLIC = 0.1;
	SPECULAR = 0.8;
}")

## Painted walls inside (alpha 1) and the outside of the house (alpha below a half, which names what it
## is made of: twenty times alpha is the place in Style.WALLS).
static func wall() -> ShaderMaterial:
	return _shader("wall", "shader_type spatial;
//COMMON
varying vec3 world;
varying vec3 side;
varying float high;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; side = NORMAL; high = VERTEX.y; }
void fragment() {
	vec3 c = lin(COLOR.rgb);
	float along = abs(side.x) > 0.5 ? world.z : world.x;
	float up = step(abs(side.y), 0.5);
	vec2 p = vec2(along, high);
	vec2 fw = fwidth(p) + 0.00001;
	float px = length(fw);
	float near = clamp(1.25 - px * 22.0, 0.0, 1.0);
	float h = 0.0;
	float r = 0.85;
	float close = clamp(1.5 - px * 95.0, 0.0, 1.0); // relief only where it is wider than a few pixels
	if (COLOR.a > 0.5) {
		c *= 0.965 + 0.07 * fbm(p * 2.2);
		float low = step(high, 0.95) * up;
		c = mix(c, c * 0.74 + vec3(0.008), low * 0.55); // the lower part, behind a rail
		float rail = (1.0 - smoothstep(0.018, 0.026, abs(high - 0.96))) * up;
		float foot = (1.0 - smoothstep(0.105, 0.115, high)) * up;
		c = mix(c, vec3(0.70, 0.71, 0.72), rail * 0.6);
		c = mix(c, vec3(0.62, 0.63, 0.65), foot);
		h = (rail * 0.010 + foot * 0.012) * close;
		c *= mix(1.0, 0.80 + 0.20 * smoothstep(0.0, 0.7, high), up); // less light reaches the corner at the floor
		r = mix(0.88, 0.5, max(rail, foot));
	} else {
		float kind = floor(COLOR.a * 20.0 + 0.5);
		vec2 g = vec2(0.6, 0.3); // blocks
		float half_ = 0.5;
		float gap = 0.006;
		if (kind == 2.0) { g = vec2(0.25, 0.083); gap = 0.0055; }
		else if (kind == 3.0) { g = vec2(0.9, 0.45); gap = 0.005; }
		else if (kind == 7.0) { g = vec2(1.5, 0.75); half_ = 0.0; gap = 0.008; }
		if (kind == 1.0) { // plaster
			c *= 0.95 + 0.09 * fbm(p * 1.4);
			h = fbm(p * 30.0) * 0.0016 * close;
		} else if (kind == 4.0) { // boards
			float n = floor(along / 0.145);
			float f = fract(along / 0.145);
			float end = step(0.994, fract(high / 2.4 + hash(vec2(n, 4.0))));
			float seam = max(1.0 - smoothstep(0.03, 0.07, min(f, 1.0 - f)), end);
			c *= 0.74 + 0.34 * hash(vec2(n, 2.0)) + 0.26 * near * (fbm(vec2(along * 30.0, high * 1.6 + n * 7.0)) - 0.45);
			c = mix(c, c * 0.3, seam * clamp(1.3 - px * 14.0, 0.25, 1.0));
			h = -seam * 0.012 * close;
			r = 0.7;
		} else if (kind == 5.0) { // steel with standing seams
			float f = fract(along / 0.5);
			float seam = 1.0 - smoothstep(0.02, 0.05, min(f, 1.0 - f));
			c *= 0.92 + 0.12 * hash(vec2(floor(along / 0.5), 1.0));
			c = mix(c, c * 1.5 + 0.01, seam * clamp(1.3 - px * 10.0, 0.2, 1.0));
			h = seam * 0.02 * close;
			METALLIC = 0.55;
			r = 0.42 + 0.1 * noise(p * 3.0);
		} else if (kind == 6.0) { // plants
			float a = fbm(p * 5.0), b = noise(p * 26.0), e = noise(p * 61.0 + 3.0);
			c = mix(c * 0.32, c * 1.35, smoothstep(0.15, 0.95, a * 0.45 + b * 0.35 + e * 0.3));
			c = mix(c, vec3(0.42, 0.40, 0.10), smoothstep(0.66, 0.8, noise(p * 2.1 + 9.0)) * 0.5);
			c = mix(c, vec3(0.75, 0.35, 0.42), step(0.90, noise(p * 19.0 + 31.0)) * step(0.55, noise(p * 0.9)) * 0.9 * near);
			h = (b * 0.03 + e * 0.012) * close;
			r = 0.9;
		} else { // stones or plates, laid in rows
			vec2 q = p / g;
			float row = floor(q.y);
			q.x += half_ * mod(row, 2.0);
			vec2 id = vec2(floor(q.x), row);
			float j = joint(fract(q), vec2(gap) / g, fw / g);
			float far_ = clamp(1.35 - px / g.y * 3.2, 0.0, 1.0); // from far away it is one even wall
			float odd = kind == 2.0 ? 0.42 : kind == 7.0 ? 0.07 : 0.2;
			c *= mix(1.0, 1.0 - odd * 0.55 + odd * hash(id + 3.0), max(far_, 0.35));
			c *= 0.93 + 0.14 * fbm(p * 6.0);
			c = mix(c, kind == 2.0 ? vec3(0.42, 0.38, 0.34) : c * 0.42, j * mix(0.25, 1.0, far_));
			h = (-j * (kind == 7.0 ? 0.02 : 0.01) + (kind == 7.0 ? 0.0 : fbm(p * 20.0) * 0.003)) * close;
			r = kind == 7.0 ? 0.45 : 0.88;
		}
		float base = (1.0 - smoothstep(0.32, 0.335, world.y)) * up * step(-0.5, world.y);
		c = mix(c, vec3(0.17, 0.175, 0.185) * (0.85 + 0.3 * fbm(p * 5.0)), base); // the foot of the house
		h = mix(h, 0.02 * close, base);
		float band = smoothstep(2.80, 2.81, high) * up; // where one floor ends
		c = mix(c, c * 0.72, band * 0.6);
		h += band * 0.015 * close;
		c *= mix(1.0, 0.78 + 0.22 * smoothstep(0.0, 1.2, world.y), up);
	}
	if (up > 0.5) { NORMAL = raise(NORMAL, VERTEX, h); }
	ALBEDO = c;
	ROUGHNESS = r;
}")

## Floors: the pattern is chosen by UV2.x: 0 carpet, 1 stone, 2 wood, 3 tiles, 4 concrete, 5 asphalt,
## 6 paving slabs, 7 gravel.
static func ground_floor() -> ShaderMaterial:
	return _shader("floor", "shader_type spatial;
//COMMON
varying vec3 world;
varying flat float kind;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = UV2.x; }
void fragment() {
	vec2 p = world.xz;
	vec3 c = lin(COLOR.rgb);
	float r = 0.9;
	vec2 fw = fwidth(p) + 0.00001;
	float px = length(fw);
	float near = clamp(1.3 - px * 16.0, 0.0, 1.0); // fine lines fade before they flicker
	float close = clamp(1.5 - px * 95.0, 0.0, 1.0); // relief only where it is wider than a few pixels
	float h = 0.0;
	if (kind < 0.5) { // carpet in squares, each turned a quarter
		vec2 i = floor(p);
		bool turned = mod(i.x + i.y, 2.0) < 1.0;
		vec2 q = turned ? p.yx : p;
		float pile = noise(q * vec2(24.0, 190.0));
		c *= 0.90 + 0.05 * hash(i) + 0.04 * (turned ? 1.0 : 0.0) + 0.12 * fbm(p * 1.3) + 0.22 * near * (pile - 0.5);
		c *= 1.0 - 0.22 * near * joint(fract(p), vec2(0.005), fw);
		r = 0.98;
		SPECULAR = 0.15;
	} else if (kind < 1.5) { // stone plates with veins, polished
		vec2 g = p / 0.75;
		vec2 id = floor(g);
		float j = joint(fract(g), vec2(0.0045), fw / 0.75);
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(fbm(p * 1.9 + hash(id) * 40.0) - 0.5));
		c *= 0.90 + 0.12 * hash(id) + 0.10 * fbm(p * 5.0 + id * 3.0);
		c = mix(c, c * 1.35 + 0.02, vein * 0.3 * near);
		c = mix(c, c * 0.5, j);
		h = -j * 0.004 * close;
		r = 0.24 + 0.16 * fbm(p * 4.0);
	} else if (kind < 2.5) { // planks
		float wide = 0.17;
		float row = floor(p.y / wide);
		float x = p.x / 1.7 + hash(vec2(row, 3.0)) * 7.0;
		vec2 id = vec2(floor(x), row);
		float j = joint(vec2(fract(x), fract(p.y / wide)), vec2(0.0014, 0.014), fw / vec2(1.7, wide));
		float grain = fbm(vec2(p.x * 1.4 + hash(id) * 30.0, p.y * 24.0));
		float line = noise(vec2(p.x * 7.0, p.y * 170.0));
		c *= 0.72 + 0.30 * hash(id) + mix(0.2, 0.40 * grain + 0.12 * line, near * 0.8 + 0.2);
		c = mix(c, c * 0.35, j);
		h = -j * 0.004 * close;
		r = 0.34 + 0.2 * grain;
	} else if (kind < 3.5) { // glazed tiles
		vec2 g = p / 0.5;
		float j = joint(fract(g), vec2(0.008), fw / 0.5);
		c *= 0.95 + 0.06 * hash(floor(g)) + 0.03 * fbm(p * 3.0);
		c = mix(c, c * 0.55, j);
		h = -j * 0.004 * close;
		r = mix(0.20 + 0.08 * hash(floor(g) + 5.0), 0.8, j * near);
	} else if (kind < 4.5) { // concrete
		c *= 0.84 + 0.2 * fbm(p * 0.9) + 0.10 * near * (noise(p * 60.0) - 0.3);
		float j = joint(fract(p / 3.0), vec2(0.002), fw / 3.0);
		c = mix(c, c * 0.62, j);
		h = -j * 0.006 * near;
		r = 0.72;
	} else if (kind < 5.5) { // asphalt
		float grit = noise(p * 75.0);
		c *= 0.84 + 0.24 * fbm(p * 0.35) + clamp(1.4 - px * 170.0, 0.0, 1.0) * 0.5 * (grit - 0.5);
		c *= 1.0 - 0.10 * step(0.63, noise(p * vec2(0.11, 0.9) + 3.0)); // mended places
		r = 0.86 - 0.15 * fbm(p * 0.5);
	} else if (kind < 6.5) { // paving slabs in a running bond
		vec2 g = p / vec2(0.8, 0.4);
		float row = floor(g.y);
		g.x += 0.5 * mod(row, 2.0);
		float j = joint(fract(g), vec2(0.008, 0.016), fw / vec2(0.8, 0.4));
		float far_ = clamp(1.3 - px * 8.0, 0.0, 1.0);
		c *= 0.88 + 0.15 * hash(vec2(floor(g.x), row)) * far_ + 0.13 * fbm(p * 2.0);
		c = mix(c, c * 0.45, j * 0.9);
		h = -j * 0.008 * near;
		r = 0.85;
	} else { // gravel
		float a = noise(p * 38.0), b = noise(p * 85.0 + 4.0);
		c *= 0.80 + 0.22 * fbm(p * 0.8) + near * 0.5 * (a * 0.6 + b * 0.4 - 0.5);
		r = 0.95;
	}
	NORMAL = raise(NORMAL, VERTEX, h);
	ALBEDO = c;
	ROUGHNESS = r;
}")

## Grass, with the company's own land a little better kept.
## The land, in the colours of its season or of a special place: two tones, and how much its grain shows.
const LAND := {
	"": [[0.23, 0.34, 0.19], [0.39, 0.48, 0.28], 0.22], "spring": [[0.25, 0.39, 0.20], [0.43, 0.55, 0.31], 0.22], "autumn": [[0.33, 0.35, 0.21], [0.50, 0.46, 0.28], 0.24],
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
	float px = length(fwidth(p));
	float near = clamp(1.4 - px * 42.0, 0.0, 1.0);
	float wide = fbm(p * 0.028) * 0.55 + fbm(p * 0.16 + 5.0) * 0.45;
	float n = mix(wide, fbm(p * 1.1), 0.3);
	vec3 c = mix(lin(vec3(DARK)), lin(vec3(LIGHT)), smoothstep(0.2, 0.8, n));
	vec2 q = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8); // not along the edges of anything
	float blade = noise(q * vec2(37.0, 21.0)) * 0.5 + noise(p * vec2(23.0, 39.0) + 3.0) * 0.5;
	c *= 1.0 + GRAIN * (near * 2.2 * (blade - 0.5) + 0.9 * (fbm(p * 0.55 + 20.0) - 0.5));
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}".replace("DARK", "%f, %f, %f" % x[0]).replace("LIGHT", "%f, %f, %f" % x[1]).replace("GRAIN", "%f" % x[2]))

## Houses of the town. UV runs in metres from the lower corner; UV2.x is the kind (0 windows one by one, 1 bands
## of glass, 2 all glass, 3 flats with balconies) and UV2.y a number of its own for every house.
static func facade() -> ShaderMaterial:
	return _shader("facade", "shader_type spatial;
//COMMON
uniform float night = 0.0;
varying flat float kind;
varying flat float seed;
void vertex() { kind = floor(UV2.x + 0.5); seed = UV2.y; }
void fragment() {
	vec3 wall = lin(COLOR.rgb);
	vec2 p = UV;
	float storey = 3.3;
	float wide = kind == 1.0 ? 2.4 : kind == 2.0 ? 1.5 : 2.2;
	vec2 g = vec2(p.x / wide, p.y / storey);
	vec2 id = floor(g);
	vec2 f = fract(g);
	vec2 px = fwidth(g) + 0.0001;
	float shop = step(id.y, 0.5);
	vec4 box = kind == 1.0 ? vec4(0.0, 0.30, 1.0, 0.86) : kind == 2.0 ? vec4(0.03, 0.05, 0.97, 0.95) : kind == 3.0 ? vec4(0.12, 0.08, 0.88, 0.82) : vec4(0.20, 0.28, 0.80, 0.84);
	if (shop > 0.5 && kind != 3.0) box = vec4(0.05, 0.06, 0.95, 0.80);
	vec2 a = smoothstep(box.xy - px, box.xy + px, f) * (1.0 - smoothstep(box.zw - px, box.zw + px, f));
	float pane = a.x * a.y;
	vec2 inner = (f - box.xy) / (box.zw - box.xy);
	float bars = kind == 2.0 ? 0.0 : kind == 1.0 ? step(fract(inner.x * 2.0), 0.04) : step(abs(inner.x - 0.5), 0.03);
	float near = clamp(1.2 - px.x * 5.0, 0.0, 1.0);
	float some = hash(id + seed * 13.0);
	wall *= 0.90 + 0.16 * fbm(p * 0.5 + seed) + 0.05 * (noise(p * 9.0) - 0.5) * near;
	wall *= 1.0 - 0.22 * smoothstep(0.94, 0.97, f.y) * near; // the line of each floor
	wall *= 0.82 + 0.18 * smoothstep(0.0, 5.0, p.y);
	vec3 glass_ = mix(vec3(0.030, 0.052, 0.072), vec3(0.10, 0.16, 0.21), some);
	float blind = step(0.62, hash(id * 1.7 + seed)) * step(1.0 - 0.75 * hash(id + 5.0), inner.y);
	glass_ = mix(glass_, vec3(0.34, 0.33, 0.30), blind * 0.7);
	glass_ = mix(glass_, vec3(0.012), (1.0 - smoothstep(0.0, 0.14, 1.0 - inner.y)) * 0.6); // the shadow of the lintel
	glass_ = mix(glass_, wall * 0.6 + 0.08, bars * near);
	if (kind == 3.0 && f.y < 0.36 && f.y > 0.05) { // railings of the balconies
		float rail = step(0.5, fract(p.x * 7.0)) * near;
		glass_ = mix(glass_, vec3(0.16, 0.17, 0.19), 0.35 + 0.5 * rail);
	}
	float lit = step(1.0 - mix(0.30, 0.95, shop * step(kind, 2.5)), hash(id * 3.1 + seed * 7.0));
	vec3 lamp = mix(vec3(1.0, 0.62, 0.28), vec3(0.75, 0.85, 1.0), step(0.75, hash(id + 21.0)));
	ALBEDO = mix(wall, glass_, pane);
	ROUGHNESS = mix(0.88, 0.10, pane * (1.0 - blind * 0.6));
	METALLIC = pane * (kind == 2.0 ? 0.55 : 0.25);
	SPECULAR = mix(0.3, 0.8, pane);
	EMISSION = lamp * lit * pane * (1.0 - bars * near) * smoothstep(0.35, 0.8, night) * (0.45 + 0.5 * hash(id + 9.0)) * (0.6 + 0.4 * inner.y);
}")

## The sky of a day: its colours, clouds that drift, the sun, and stars once it is dark.
static func heaven() -> ShaderMaterial:
	return _shader("heaven", "shader_type sky;
//COMMON
uniform vec3 top : source_color = vec3(0.25, 0.47, 0.75);
uniform vec3 rim : source_color = vec3(0.75, 0.84, 0.90);
uniform vec3 land : source_color = vec3(0.55, 0.62, 0.55);
uniform vec3 cloud : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shade : source_color = vec3(0.62, 0.68, 0.76);
uniform float cover = 0.45;
uniform float dark = 0.0;
uniform float drift = 0.0;
void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(rim, top, pow(up, 0.55));
	float s = LIGHT0_ENABLED ? max(dot(d, LIGHT0_DIRECTION), 0.0) : 0.0;
	c += LIGHT0_COLOR * (1.0 - dark) * (1.0 - cover * 0.8) * (pow(s, 24.0) * 0.22 + pow(s, 900.0) * 5.0 * float(!AT_CUBEMAP_PASS));
	if (dark > 0.05 && !AT_CUBEMAP_PASS && d.y > 0.0) {
		vec2 q = d.xz / (d.y + 0.35) * 90.0;
		vec2 i = floor(q);
		float on = step(0.985, hash(i)) * (1.0 - smoothstep(0.05, 0.22, length(fract(q) - 0.5)));
		c += vec3(0.9, 0.95, 1.0) * on * dark * (0.4 + 0.6 * hash(i + 7.0)) * smoothstep(0.02, 0.3, d.y);
	}
	if (d.y > 0.0) {
		vec2 q = d.xz / (d.y + 0.16) * 1.15 + vec2(drift, drift * 0.35);
		q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q; // no edges along north and east
		q += (vec2(fbm(q * 2.3 + 4.0), fbm(q * 2.3 + 17.0)) - 0.5) * 0.55;
		float a = fbm(q) * 0.62 + fbm(q * 3.7 + 9.0) * 0.26 + fbm(q * 11.0) * 0.12;
		float b = fbm(q + LIGHT0_DIRECTION.xz * 0.22) * 0.62 + fbm(q * 3.7 + 9.0 + LIGHT0_DIRECTION.xz * 0.5) * 0.26;
		float edge = mix(0.68, 0.22, cover);
		float thick = smoothstep(edge, edge + 0.24, a);
		vec3 k = mix(shade, cloud, clamp(0.62 + (a - b) * 3.2, 0.0, 1.0));
		c = mix(c, k, thick * smoothstep(0.0, 0.10, d.y) * 0.94);
	}
	COLOR = mix(c, land, smoothstep(0.0, -0.03, d.y));
}")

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

## People: one mesh whose limbs the shader turns. UV2.y names the limb and UV2.x how far it follows the elbow or
## the knee; UV.x is the garment. Faces, collars, buttons and seams are painted here, where they lie on the body.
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
instance uniform float wear = 0.0; // 0 T-shirt, 1 shirt, 2 jumper, 3 jacket, 4 hoodie; behind the point: which of them
vec3 bend(vec3 p, vec3 pivot, float a) { p -= pivot; float s = sin(a), c = cos(a); return pivot + vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c); }
vec3 spin(vec3 p, vec3 pivot, float a) { p -= pivot; float s = sin(a), c = cos(a); return pivot + vec3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c); }
vec3 tilt(vec3 p, vec3 pivot, float a) { p -= pivot; float s = sin(a), c = cos(a); return pivot + vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z); }
vec3 pose(vec3 p, float limb, float follow, bool dir) {
	vec3 o = dir ? vec3(0.0) : vec3(1.0);
	float sd = (limb > 1.5 && limb < 3.5) || (limb > 5.5 && limb < 7.5) ? -1.0 : 1.0;
	bool left = sd < 0.0;
	if (limb > 5.5) {
		vec3 hip = vec3(0.095 * sd, 0.93, 0.0) * o;
		vec3 knee = vec3(0.095 * sd, 0.5, 0.01) * o;
		float h = left ? legs.x : legs.z;
		float k = left ? legs.y : legs.w;
		if (limb > 6.5 && limb < 7.5 || limb > 8.5) follow = 1.0;
		p = bend(p, knee, k * follow);
		return bend(p, hip, -h);
	}
	vec3 waist = vec3(0.0, 0.98, 0.0) * o;
	if (limb > 1.5) {
		vec3 sh = vec3(0.205 * sd, 1.41, 0.0) * o;
		vec3 el = vec3(0.232 * sd, 1.14, 0.0) * o;
		float s = left ? arms.x : arms.z;
		float e = left ? arms.y : arms.w;
		if (limb > 2.5 && limb < 3.5 || limb > 4.5) follow = 1.0;
		p = bend(p, el, -e * follow);
		p = bend(p, sh, -s);
		p = tilt(p, sh, (body.w - 0.06) * sd);
	} else if (limb > 0.5) {
		vec3 neck = vec3(0.0, 1.5, 0.0) * o;
		p = bend(p, neck, body.z);
		p = spin(p, neck, body.y);
	}
	return bend(p, waist, body.x);
}
varying flat float cloth;
varying flat float part;
varying vec3 at;
varying float open;
void vertex() {
	cloth = UV.x;
	part = UV2.y;
	at = VERTEX;
	float t = fract(TIME * 0.23 + hash(shirt.rg * 17.0 + skin.rb));
	open = smoothstep(0.0, 0.012, abs(t - 0.02)); // they blink
	NORMAL = normalize(pose(NORMAL, UV2.y, UV2.x, true));
	if (part > 0.5 && part < 1.5) { VERTEX = vec3(0.0, 1.5, 0.0) + (VERTEX - vec3(0.0, 1.5, 0.0)) * 1.1; } // a head a little larger than life reads better from above
	VERTEX = pose(VERTEX, UV2.y, UV2.x, false);
}
float oval(vec2 p, vec2 r, float soft) { float d = length(p / r); return 1.0 - smoothstep(1.0 - soft / min(r.x, r.y), 1.0 + soft / min(r.x, r.y), d); }
void fragment() {
	vec3 flesh = skin.rgb, locks = hair.rgb * 0.8, fabric = mix(vec3(dot(shirt.rgb, vec3(0.3, 0.59, 0.11))), shirt.rgb, 0.88) * 0.92; // already light, not paint
	vec3 c = lin(COLOR.rgb);
	float r = 0.82;
	float px = max(fwidth(at.x), fwidth(at.y)) * 0.6 + 0.00005;
	float fine = clamp(1.4 - px * 260.0, 0.0, 1.0);
	float kind = floor(wear);
	float which = fract(wear);
	vec3 trim = which < 0.25 ? vec3(0.80, 0.82, 0.85) : which < 0.5 ? vec3(0.45, 0.60, 0.80) : which < 0.75 ? vec3(0.03, 0.035, 0.05) : vec3(0.82, 0.76, 0.66);
	bool arm = part > 1.5 && part < 5.5;
	if (cloth < 0.5) {
		c = flesh;
		r = 0.55;
		if (part > 0.5 && part < 1.5 && at.y > 1.53) {
			float front = smoothstep(0.02, 0.05, at.z);
			vec2 e = vec2(abs(at.x) - 0.037, at.y - 1.662);
			vec3 warm = c * vec3(1.0, 0.70, 0.64);
			c = mix(c, warm, front * 0.5 * (1.0 - smoothstep(0.0, 0.03, length(vec2(abs(at.x) - 0.058, at.y - 1.618)))));
			c = mix(c, c * 0.74, front * oval(e - vec2(0.0, 0.004), vec2(0.024, 0.016), 0.006) * 0.55); // the hollow of the eye
			float white = front * oval(e, vec2(0.0160, 0.0004 + 0.0080 * open), px);
			vec3 look = mix(vec3(0.66), vec3(0.05, 0.03, 0.02) + locks * 0.12, oval(e - vec2(0.0, 0.0012), vec2(0.0084), px));
			look = mix(look, vec3(0.004), oval(e - vec2(0.0, 0.0012), vec2(0.0046), px));
			look = mix(look, vec3(1.0), oval(vec2(at.x - sign(at.x) * 0.037 - 0.003, e.y - 0.003), vec2(0.0018), px));
			c = mix(c, look, white);
			float lid = front * (1.0 - smoothstep(0.0014, 0.0014 + px, abs(e.y - 0.0082 * open * sqrt(max(0.0, 1.0 - pow(e.x / 0.0175, 2.0)))))) * step(abs(e.x), 0.018);
			c = mix(c, vec3(0.02, 0.012, 0.01), lid * 0.85);
			float brow = front * (1.0 - smoothstep(0.0028, 0.0028 + px, abs(e.y - 0.0215 + e.x * e.x * 9.0 - e.x * 0.05))) * step(abs(e.x), 0.0205);
			c = mix(c, locks * 0.7, brow * 0.9);
			float smile = at.y - 1.5905 - at.x * at.x * 5.0;
			float lips = front * (1.0 - smoothstep(0.0042, 0.0042 + px, abs(smile))) * (1.0 - smoothstep(0.021, 0.026, abs(at.x)));
			c = mix(c, flesh * vec3(0.78, 0.42, 0.40), lips * 0.8);
			c = mix(c, vec3(0.06, 0.02, 0.02), front * (1.0 - smoothstep(0.0008, 0.0008 + px, abs(smile))) * step(abs(at.x), 0.022) * 0.7);
			if (cloth > 0.15) { // a beard
				float edge = mix(1.606, 1.652, smoothstep(0.03, 0.088, abs(at.x) + max(0.0, -at.z) * 0.5));
				float hairs = 1.0 - smoothstep(edge - 0.008, edge + 0.004, at.y + 0.006 * (noise(at.xy * 420.0) - 0.5));
				float mouth = oval(vec2(at.x, at.y - 1.5905), vec2(0.026, 0.0075), 0.003);
				float lip = (1.0 - smoothstep(0.003, 0.006, abs(at.y - 1.6055 + at.x * at.x * 6.0))) * step(abs(at.x), 0.03) * front;
				c = mix(c, locks * (0.7 + 0.5 * noise(at.xy * vec2(500.0, 160.0))), clamp(max(hairs * (1.0 - mouth), lip), 0.0, 1.0) * 0.94);
			}
		}
	} else if (cloth < 1.5) {
		float way = atan(at.x, at.z + 0.02);
		float lock = noise(vec2(way * 16.0, at.y * 14.0)) * 0.6 + noise(vec2(way * 44.0, at.y * 20.0)) * 0.4;
		c = locks * mix(1.0, 0.55 + 0.9 * lock, fine);
		c += locks * 0.22 * smoothstep(0.5, 1.0, lock) * smoothstep(1.70, 1.78, at.y) * fine;
		r = 0.5;
	} else if (cloth < 2.5) {
		c = fabric;
		float fold = noise(vec2(at.x * 14.0 + at.z * 9.0, at.y * 9.0)) * 0.6 + noise(at.xy * vec2(40.0, 23.0)) * 0.4;
		c *= 0.86 + 0.28 * fold * mix(0.6, 1.0, fine);
		bool front = at.z > 0.0 && !arm;
		if (kind < 0.5) { // T-shirt: bare arms
			if (arm && at.y < 1.235) { c = flesh; r = 0.55; }
			else if (arm && at.y < 1.25) c *= 0.7;
			else if (front && which > 0.6) c = mix(c, trim, oval(vec2(at.x, at.y - 1.30), vec2(0.05, 0.036), px) * 0.75);
			c = mix(c, c * 0.7, (1.0 - smoothstep(0.004, 0.004 + px, abs(at.y - 1.462))) * float(!arm));
		} else if (kind < 1.5) { // shirt
			if (which > 0.4) c *= 1.0 - 0.22 * step(0.72, fract((arm ? at.x * 1.0 + at.z : at.x) * 60.0)) * fine;
			if (front) {
				c = mix(c, c * 0.62, (1.0 - smoothstep(0.0012, 0.0012 + px, abs(abs(at.x) - 0.013))));
				c = mix(c, vec3(0.85), oval(vec2(at.x, (fract(at.y / 0.075) - 0.5) * 0.075), vec2(0.0046), px));
				float v = (at.y - 1.425) * 0.75; // open at the neck
				if (abs(at.x) < v) { c = flesh; r = 0.55; }
				else if (abs(at.x) < v + 0.026 && at.y > 1.43) c = min(vec3(1.0), c * 1.25);
			}
			if (arm && at.y < 0.985) c *= at.y > 0.977 ? 0.5 : 1.12;
			if (!arm && at.y < 0.975) c *= 0.8;
		} else if (kind < 2.5) { // jumper
			float knit = 0.5 + 0.5 * sin(at.x * 420.0 + at.z * 420.0);
			bool rib = !arm && (at.y < 0.985 || at.y > 1.462) || arm && at.y < 0.985;
			c *= mix(1.0, 0.9 + 0.2 * knit, fine) * (rib ? 0.8 : 1.0);
			if (which > 0.55 && !rib) c = mix(c, trim, step(abs(at.y - 1.27), 0.022) * 0.8);
			r = 0.95;
		} else if (kind < 3.5) { // jacket over a shirt, some with a tie
			c = mix(fabric * 0.42, vec3(0.035, 0.04, 0.055), 0.45) * (0.84 + 0.3 * fold);
			if (front) {
				float v = clamp((at.y - 1.13) * 0.235, 0.0, 0.074);
				if (abs(at.x) < v) {
					c = vec3(0.78, 0.80, 0.83) * (0.9 + 0.15 * fold);
					float tie = at.y > 1.44 ? 0.013 : mix(0.021, 0.010, smoothstep(1.16, 1.44, at.y));
					if (which < 0.6 && abs(at.x) < tie) c = fabric * (0.8 + 0.4 * step(0.5, fract((at.y + at.x) * 34.0)) * fine);
					else if (which >= 0.6 && at.y > 1.43 && abs(at.x) < (at.y - 1.43) * 0.7) { c = flesh; r = 0.55; }
				} else {
					float lapel = 1.0 - smoothstep(0.0, 0.002 + px, abs(abs(at.x) - v - 0.036 * smoothstep(1.13, 1.3, at.y)));
					c = mix(c, c * 0.35, lapel * step(1.14, at.y));
					c = mix(c, c * 0.3, (1.0 - smoothstep(0.001, 0.001 + px, abs(at.x))) * step(at.y, 1.13));
					c = mix(c, vec3(0.01), oval(vec2(at.x - 0.006, at.y - 1.105), vec2(0.006), px));
					c = mix(c, c * 0.45, (1.0 - smoothstep(0.0015, 0.0015 + px, abs(at.y - 1.04))) * step(0.06, abs(at.x)) * step(abs(at.x), 0.125));
				}
			}
			if (arm && at.y < 0.955) c = vec3(0.78, 0.80, 0.83);
			r = 0.8;
		} else { // hoodie
			bool rib = !arm && at.y < 0.985 || arm && at.y < 0.985;
			c *= rib ? 0.75 : 1.0;
			if (front) {
				float pocket = abs(abs(at.x) - mix(0.105, 0.065, smoothstep(1.02, 1.13, at.y)));
				c = mix(c, c * 0.45, (1.0 - smoothstep(0.0015, 0.0015 + px, pocket)) * step(1.0, at.y) * step(at.y, 1.13));
				c = mix(c, c * 0.45, (1.0 - smoothstep(0.0015, 0.0015 + px, abs(at.y - 1.13))) * step(abs(at.x), 0.065));
				c = mix(c, trim, (1.0 - smoothstep(0.003, 0.003 + px, abs(abs(at.x) - 0.03))) * step(1.33, at.y) * step(at.y, 1.45));
			}
			r = 0.93;
		}
	} else if (cloth < 3.5) {
		c = legs_color.rgb;
		float fold = fbm(vec2(at.x * 11.0 + at.z * 11.0, at.y * 5.0));
		c *= 0.88 + 0.24 * fold;
		if (part > 5.5) {
			c = mix(c, c * 0.55, (1.0 - smoothstep(0.0015, 0.0015 + px, abs(at.z - 0.004))) * step(0.12, abs(at.x)));
		}
		c = mix(c, vec3(0.025, 0.016, 0.010), step(0.952, at.y) * step(at.y, 0.985) * step(part, 0.5));
		r = 0.88;
	} else if (cloth > 4.5) { // shoes: leather or trainers
		float s = fract(which * 7.0 + 0.3);
		vec3 upper = s < 0.4 ? vec3(0.018, 0.019, 0.022) : s < 0.65 ? vec3(0.10, 0.045, 0.02) : s < 0.85 ? vec3(0.60, 0.61, 0.62) : fabric * 0.5;
		c = at.y < 0.022 ? (s < 0.65 ? vec3(0.012) : vec3(0.7)) : upper;
		r = s < 0.65 ? 0.35 : 0.75;
	} else {
		r = 0.35;
	}
	ALBEDO = c;
	ROUGHNESS = r;
	SPECULAR = cloth < 0.5 ? 0.4 : 0.3;
}")
