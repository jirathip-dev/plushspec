# PlushSpec Maths & Lighting Reference (Schema v1)

Canonical mathematical contract shared by **plush-kit** (Swift / Metal raymarcher) and **loom** (Rust / wgpu).
Any formula change requires bumping `schema_version` and updating `spec/fixtures/sdf-conformance-v1.json`.
Both Swift and Rust conformance test suites must match every fixture to `<= 1e-5`.

---

## 1. Coordinate System & Units

- **Units:** Metres (`1.0` = 1 metre; standard bipedal plush height ~`1.55 m` in diorama space, scaled by consumer).
- **Axes:** Right-handed, **+Y up**, **+X right**, **+Z forward** (character faces `+Z` at `facing_yaw = 0`).
- **2D Rotation (`rot2(v, a)`):**
  ```
  rot2((x, y), a) = (cos(a) * x - sin(a) * y, sin(a) * x + cos(a) * y)
  ```
- **Colors:** Stored in JSON as sRGB `[r, g, b]` in `0.0...1.0`. Converted to linear before lighting via `pow(c, 2.2)` and tone-mapped back to sRGB via ACES filmic + `pow(c, 1.0 / 2.2)`.

---

## 2. Smooth Union (`smin`, Polynomial k)

Given distances `a`, `b` and smoothing radius `k > 0`:
```
h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
smin(a, b, k) = mix(b, a, h) - k * h * (1.0 - h)
```
Where `mix(x, y, t) = x * (1.0 - t) + y * t`. If `k <= 0`, returns `min(a, b)`.

## 2b. Reading Files: Versions and Unknown Keys

- **Version first.** A reader decodes only `schema_version` before anything else. Any value but `1` is refused as an unsupported version, whatever the rest of the file holds. A negative or non-integer version is malformed JSON.
- **Plush and scene files are read leniently.** A reader ignores keys it does not know, so a newer writer can add optional fields without breaking older readers. The schemas say the same (`additionalProperties: true`). Required fields, vector lengths (3, or 2 for `pos_xz`) and each shape kind's required fields (§3) are still enforced.
- **Outfit files are read strictly.** Any key outside §6's list is refused, so a body field put in an outfit fails loudly (`outfit.schema.json` has `additionalProperties: false`).

---

## 3. Primitive Signed Distance Functions

`sphere`, `ellipsoid`, `roundBox`, and `cylinder` are evaluated in local point `p - center`.
`capsule` and `roundCone` use world-space endpoints `a` and `b` directly and ignore `center`.

### 3.1 `sphere` (required: `center`, `r`)
```
sdSphere(p, r) = length(p) - r
```

### 3.2 `ellipsoid` (required: `center`, `radii = (rx, ry, rz)`)
```
k0 = length(p / r)
k1 = length(p / (r * r))
sdEllipsoid(p, r) = k0 * (k0 - 1.0) / max(k1, 1e-5)
```

### 3.3 `roundBox` (required: `center`, `half_extents = (bx, by, bz)`, `r`)
```
q = abs(p) - b + r
sdRoundBox(p, b, r) = length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r
```

### 3.4 `capsule` (required: `a`, `b`, `r`)
```
pa = p - a
ba = b - a
h  = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0)
sdCapsule(p, a, b, r) = length(pa - ba * h) - r
```

### 3.5 `roundCone` (required: `a`, `b`, `r1`, `r2`)
```
ba  = b - a
l2  = dot(ba, ba)
rr  = r1 - r2
a2  = l2 - rr * rr
il2 = 1.0 / max(l2, 1e-5)
pa  = p - a
y   = dot(pa, ba)
z   = y - l2
d   = pa * l2 - ba * y
x2  = dot(d, d)
y2  = y * y * l2
z2  = z * z * l2
k   = sign(rr) * rr * rr * x2
if sign(z) * a2 * z2 > k:  return sqrt(x2 + z2) * il2 - r2
if sign(y) * a2 * y2 < k:  return sqrt(x2 + y2) * il2 - r1
return (sqrt(x2 * a2 * il2) + y * rr) * il2 - r1
```

### 3.6 `cylinder` (required: `center`, `r`, `h`)
```
d = abs(vec2(length(p.xz), p.y)) - vec2(r, h)
sdCylinder(p, r, h) = min(max(d.x, d.y), 0.0) + length(max(d, 0.0))
```

---

## 4. Plush Fleece Lighting Model

Inputs (all direction vectors normalized with `v / max(length(v), 1e-6)`; both readers use exactly this `1e-6` guard; colors in **linear** RGB):
- `n`: surface normal
- `l`: key light direction (toward light)
- `v`: view direction (toward camera)
- `albedo`: linear base material color
- `keyCol`: linear key light color
- `ambCol`: linear ambient bounce color
- `rimCol`: linear velvet rim color
- `wrap`: wrap-diffuse softness (default `0.52` for plush fleece, `0.20` for hard props)
- `rimStrength`: velvet Fresnel strength (default `0.50` for plush fleece)
- `fuzz`: optional triplanar/sherpa fuzz modulation scalar in `0.0...1.0` (`wool = 0.93 + 0.12 * fuzz`)
- `ao`: ambient occlusion in `0.0...1.0`

Equations:
```
albedoFuzzed = albedo * (0.93 + 0.12 * fuzz)
diffKey      = clamp((dot(n, l) + wrap) / (1.0 + wrap), 0.0, 1.0)
hemi         = 0.68 + 0.32 * n.y
fresnel      = pow(1.0 - max(dot(n, v), 0.0), 2.5)
lit          = albedoFuzzed * (keyCol * diffKey + ambCol * hemi) * ao
             + mix(albedoFuzzed, rimCol, 0.50) * fresnel * rimStrength * ao
```

ACES filmic tone map:
```
acesFilm(x) = clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0)
```

---

## 5. Canonical Shared Plush Skeleton & Procedural Gait

Every plush species shares one canonical bipedal skeleton so locomotion, emote, and physics improvements apply uniformly across **plush-kit** (Swift / Metal) and **loom** (Rust / wgpu):

```
root -> pelvis(y = pelvis_y) -> torso(top = torso_top_y) -> head(y = head_y) -> { ear_l, ear_r }
                             ├─> { arm_l(-shoulder_x), arm_r(+shoulder_x) }
                             ├─> { foot_l(-hip_x), foot_r(+hip_x) }
                             └─> tail(z = tail_base_z)
```

Given per-plush `gait` parameters, cycle `phase` (radians), and normalized `speed` (`s = clamp(speed, 0.0, 1.0)`):
```
sin_p           = sin(phase)
cos_p           = cos(phase)
hop_wave        = abs(sin(phase))
foot_l_z        = stride_length * sin_p * s
foot_r_z        = -foot_l_z
foot_l_y        = step_height * max(0.0, cos_p) * s
foot_r_y        = step_height * max(0.0, -cos_p) * s
pelvis_y_offset = (body_bob * (1.0 - hop_bias) * abs(sin_p) + body_bob * hop_bias * hop_wave * hop_wave) * s
torso_roll      = 0.085 * sin_p * s
arm_l_swing     = -arm_swing * sin_p * s
arm_r_swing     = arm_swing * sin_p * s
ear_bounce      = ear_bounce * sin(phase * 2.0 - 0.45) * s
tail_yaw        = tail_sway * cos_p * s
```

## 6. Outfits (`*.outfit.json`, schema `outfit.schema.json`)

An outfit adds wearable extras to any plush. It never changes the body.

- **What an outfit may set:** `accessories.footwear`, `accessories.chalk_dust` (0 to 1), `accessories.chalk_bucket`, `palette.shoe_upper`, `palette.shoe_sole`, `palette.shoe_accent`. Every one is optional.
- **What it may not set:** anything else: shapes, proportions, ears, tail, face, skeleton, gait, voice, or any other colour. A reader refuses an outfit with any other key, so a body field put in an outfit fails loudly.
- **Merge rule (`wearing`):** start from the base plush; each field the outfit sets replaces the base value; every other field stays the base value. Applying an outfit is pure: the base plush is unchanged.
- **Why:** the body lives in one place. Polishing a base plush improves every outfit it wears.
- **Defaults on the plush:** `accessories.chalk_dust` defaults to `0` and `accessories.chalk_bucket` to `false`, and `palette.shoe_accent` is optional (renderers fall back to `shoe_upper`), when a plush leaves them out.
- **Fixture:** `fixtures/neutral-outfit.outfit.json` worn by `fixtures/neutral-plush.plush.json`. Both readers check that the outfit's fields win and every other field equals the base.
