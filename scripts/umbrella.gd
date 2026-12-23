class_name Umbrella
extends Node2D
## A broken child's umbrella, simulated as a spring.
##
## `open` says how open the canopy is: 0 is closed, 1 is open, FLIPPED is inside out.
## A damped spring drives it, and moving air and blocked hits push on the same spring.
## Blooming, parrying, gliding and flipping inside out all come out of that one number.
##
## Angles are in "facing space": 0 points the way the duck faces and -PI/2 points up.

signal bloomed(strength: float)
signal flipped_out

# --- The spring. Raise SPRING for a snappier umbrella, lower DAMPING for more wobble.
const SPRING := 420.0
const DAMPING := 17.0
const CLOSE_SPRING := 900.0
const CLOSE_DAMPING := 46.0
const NORMAL_BLOOM_SPEED := 10.4  ## Opening speed in still air. Counts as strength 1.

# --- Turning inside out.
const FLIP_POINT := 1.42
const FLIPPED := 1.8
const RIB_LIMIT := 130000.0  ## Air faster than about 360 pixels a second starts to bend the ribs.
const AIR_ON_RIBS := 0.0075  ## How hard air above that limit pushes them.

# --- Air. CATCH sets the glide's falling speed, SLIP sets its top speed sideways.
const CATCH := 0.30
const SLIP := 0.011
const LIFT := 1.8  ## Air rushing along the canopy holds it up, like a wing. Raise it for longer glides.
const LIFT_LIMIT := 180.0  ## Faster than this adds no more lift.
const SAFE_WIND := 340.0  ## Wind alone never pushes harder than this. Only your own speed breaks the ribs.
const OUTER_SIDE := 0.1  ## The rounded outside lets most of the air slide past.

const SHAFT := 21.0
const RIB := 18.0
const RIBS := 8
const TILT := 0.26

const REDS: Array[Color] = [Color("#7d1f2c"), Color("#b52b34"), Color("#e2463f"), Color("#ff7a5c")]
const DEEP_REDS: Array[Color] = [Color("#6d1a28"), Color("#9c2530"), Color("#c23838"), Color("#e8584a")]
const INSIDES: Array[Color] = [Color("#4c1a2a"), Color("#6b2432")]

var open := 0.0
var open_vel := 0.0
var angle := deg_to_rad(-125.0)
var angle_vel := 0.0
var aim := deg_to_rad(-125.0)
var stiff_aim := 900.0

var wants_open := false
var flipped := false
var coil := 0.0  ## 0 to 1: how tightly a charged attack is squeezing the spring.
var tension := 0  ## 0 to 3: energy stored from blocked hits.
var stress := 0.0  ## Reaches 1 and the canopy gives way.
var spin := 0.2
var spin_vel := 0.0
var extend := 0.0  ## How far a thrust pushes the umbrella out.
var flat := 1.0  ## Below 1 it is foreshortened, because it is swinging past in front.
var boat := false  ## Upside down on the water with the duck inside.
var air_load := 0.0  ## Set by the duck: the air pushing into the canopy.

var seized := false  ## Something is holding it shut.
var lift := LIFT  ## A bigger bird gets a little more out of both of these.
var slip := SLIP

# --- The tug: the umbrella slides forwards through the wing until its handle hooks on something.
const HOOK_TIME := 0.12
var hooking := false
var hook := 0.0  ## 0 is held as usual, 1 is hooked on.
var hook_at := Vector2.ZERO  ## What the handle holds on to, in this node's own space.
var strain := 0.0  ## 0 to 1: how hard it is being pulled. The shaft trembles.
var wet := 0.0  ## 0 to 1: how much black rain runs down it.

var _driven := false  ## A swing is moving it by hand this step.
var _armed := false
var _opening := false  ## The first swing outwards. Later wobbles do not count as opening.
var _fresh := 1.0
var _since_block := 9.0
var _rib_off: PackedFloat32Array = []
var _rib_vel: PackedFloat32Array = []
var _time := 0.0


func _ready() -> void:
	_rib_off.resize(RIBS)
	_rib_vel.resize(RIBS)


func press_open() -> void:
	if wants_open or flipped or seized:
		return
	wants_open = true
	_armed = open < 0.45
	_opening = true


func release() -> void:
	wants_open = false
	_armed = false


## Moves the umbrella along a swing. It keeps its speed when the swing lets go of it.
func drive(to: float, dt: float) -> void:
	angle_vel = wrapf(to - angle, -PI, PI) / maxf(dt, 0.0001)
	angle = wrapf(to, -PI, PI)
	aim = angle
	_driven = true


## Bursts half open and shuts again.
func pop() -> void:
	open = 0.75
	open_vel = 6.0
	jolt(8.0)


func step(dt: float) -> void:
	_time += dt
	_since_block += dt
	hook = move_toward(hook, 1.0 if hooking else 0.0, dt / HOOK_TIME)
	var target := 1.0 if wants_open else -0.16 * coil
	if _driven and not wants_open:  # Loose cloth billows when it is swung.
		target = 0.17 * clampf(absf(angle_vel) / 24.0, 0.0, 1.0)
	var k := SPRING if wants_open else CLOSE_SPRING
	var c := DAMPING if wants_open else CLOSE_DAMPING
	if flipped:
		target = FLIPPED
		k = SPRING
		c = DAMPING * 0.8
	var push := (target - open) * k - open_vel * c
	if open > 0.08 and not flipped:
		push += maxf(0.0, air_load - RIB_LIMIT) * AIR_ON_RIBS + air_load * 0.0004
	open_vel += push * dt
	open = clampf(open + open_vel * dt, -0.2, 2.1)
	if open > 0.2 and open_vel <= 0.0:
		_opening = false

	# The moment the canopy is half way out is when it shoves the air.
	if _armed and open > 0.5 and open_vel > 0.0:
		_armed = false
		bloomed.emit(minf(2.4, open_vel / NORMAL_BLOOM_SPEED * lerpf(0.55, 1.0, _fresh)))
		_fresh = 0.0
	if not wants_open:
		_fresh = minf(1.0, _fresh + dt / 0.28)
	if not flipped and open > FLIP_POINT:
		flip()

	if _since_block > 1.2:
		stress = maxf(0.0, stress - dt * 0.4)
	if _since_block > 2.6 and tension > 0:
		tension = 0

	var heavy := 0.45 if open > 0.5 else 1.0
	if not _driven:
		angle_vel += (wrapf(aim - angle, -PI, PI) * stiff_aim * heavy
				- angle_vel * 1.25 * sqrt(stiff_aim * heavy)) * dt
		angle = wrapf(angle + angle_vel * dt, -PI, PI)
	_driven = false
	spin += spin_vel * dt
	spin_vel = move_toward(spin_vel, 0.0, dt * (26.0 + absf(spin_vel) * 2.4))

	# Each rib lags a little behind the others. This is only for looks.
	var flutter := clampf(absf(air_load) * 0.00012, 0.0, 3.0)
	for i in RIBS:
		var kick := sin(_time * 47.0 + i * 2.1) * flutter * 26.0 - open_vel * 1.6
		_rib_vel[i] += (-_rib_off[i] * 520.0 - _rib_vel[i] * 15.0 + kick) * dt
		_rib_off[i] = clampf(_rib_off[i] + _rib_vel[i] * dt, -0.5, 0.5)


## Turns the canopy inside out.
func flip() -> void:
	flipped = true
	wants_open = false
	_armed = false
	tension = 0
	stress = 0.0
	open = maxf(open, 1.3)
	open_vel = maxf(open_vel, 9.0)
	flipped_out.emit()


## Whips it back into shape.
func unflip() -> void:
	flipped = false
	open = 0.9
	open_vel = -8.0
	_fresh = 1.0


## A blocked hit dents the canopy, and the energy stays in the ribs. True if it gave way.
func absorb(force: float, strain: float) -> bool:
	_since_block = 0.0
	tension = mini(3, tension + 1)
	stress += strain
	open_vel -= 13.0 * force
	jolt(9.0 * force)
	if stress >= 1.0:
		flip()
		return true
	return false


func perfect() -> void:
	_since_block = 0.0
	tension = 3
	stress = 0.0
	open_vel += 5.0
	jolt(12.0)


func jolt(power: float) -> void:
	for i in RIBS:
		_rib_vel[i] += randf_range(-power, power)


## True while the canopy is still flying outwards. A hit caught now is a perfect parry.
func is_expanding() -> bool:
	return _opening and wants_open and not flipped and open > 0.06 and open_vel > 2.0 and stress < 0.9


func is_shield() -> bool:
	return open > 0.3 and not flipped


## How much air the canopy catches, from 0 to about 1.
func area() -> float:
	if flipped:
		return 0.16
	return pow(clampf(open, 0.0, 1.12), 1.5)


## Slows, lifts and steers something held under the canopy. Returns the new velocity.
## `normal` is the world direction the tip points in. `ease` below 1 lets air slip through.
func catch_air(velocity: Vector2, wind: Vector2, normal: Vector2, dt: float, ease := 1.0) -> Vector2:
	var a := area() * ease
	var rel := wind - velocity
	var into := rel.dot(normal)
	var along := rel - normal * into
	# Solved so that one step can never overshoot, however fast the air is.
	var grip := CATCH * a * (1.0 + lift * minf(along.length(), LIFT_LIMIT) * 0.01 if into > 0.0 else OUTER_SIDE)
	air_load = into * absf(into) if into < SAFE_WIND else pow(maxf(SAFE_WIND, minf(into, -velocity.dot(normal))), 2.0)
	velocity += normal * (into - into / (1.0 + grip * absf(into) * dt))
	velocity += along - along / (1.0 + slip * a * along.length() * dt)
	return velocity


## Points in this node's own space.
func tip() -> Vector2:
	return Vector2.from_angle(angle) * (SHAFT + 4.0 + extend) * Vector2(1.0, flat)


func canopy_center() -> Vector2:
	return Vector2.from_angle(angle) * (SHAFT - 5.0 + extend)


func canopy_radius() -> float:
	return RIB * 0.92 * clampf(open, 0.0, 1.15)


## The end of a rib, where water drips off.
func rim(i: int) -> Vector2:
	var n := Vector2.from_angle(angle)
	return _rib_point(i, 1.0, n, n.orthogonal(), n * (SHAFT + extend))


## The end of the handle, where the counter hangs.
func handle_end() -> Vector2:
	if boat or hooking or not (open > 0.3 or extend > 1.0):
		return Vector2.ZERO
	var n := Vector2.from_angle(angle)
	return n * (minf(extend, 4.0) - 4.0) - n.orthogonal() * 4.0


# --------------------------------------------------------------------------- drawing

func _rib_point(i: float, part: float, n: Vector2, side: Vector2, apex: Vector2) -> Vector2:
	var idx := int(i) % RIBS
	var o := open + _rib_off[idx] * clampf(open + 0.12, 0.0, 1.0)
	if idx == 5:
		o -= 0.07 * clampf(open, 0.0, 1.0)  # One rib is bent. It is a broken umbrella.
	var lean := 0.17 + 1.02 * clampf(o, 0.0, 1.0) + maxf(0.0, o - 1.0) * 1.25
	var bend := 1.0 * clampf(o, 0.0, 1.0) - clampf((o - 1.25) * 2.4, 0.0, 1.0) * 1.7
	var along := 0.0
	var out := 0.0
	var steps := 4
	for s in steps:
		var f := (s + 0.5) / steps * part
		var th := lean + bend * (0.5 - f)
		along += cos(th) * RIB * part / steps
		out += sin(th) * RIB * part / steps
	var phi := spin + i * TAU / RIBS
	return apex - n * (along + out * sin(phi) * TILT) + side * out * cos(phi)


func _panel(i: int, n: Vector2, side: Vector2, apex: Vector2, inside: bool, on: CanvasItem = self) -> void:
	var phi := spin + (i + 0.5) * TAU / RIBS
	var odd := i % 2 == 1
	var torn := i == 6
	# Light comes from above, a little to one side.
	var facing_light := (n * 0.55 + side * cos(phi) * 0.75).dot(Vector2(0.35, -0.94))
	var tone := clampi(int(1.6 + facing_light * 1.7 + hook), 0, 2)  # Hooked on, its bright side is up.
	var parts: Array[float] = [0.0, 0.5, 0.78 if torn else 1.0]
	for b in 2:
		var a0 := _rib_point(i, parts[b], n, side, apex)
		var a1 := _rib_point(i, parts[b + 1], n, side, apex)
		var b0 := _rib_point(i + 1, parts[b], n, side, apex)
		var b1 := _rib_point(i + 1, parts[b + 1], n, side, apex)
		var col: Color
		if inside:
			col = INSIDES[1 if b == 0 else 0]
		else:
			var step_tone := clampi(tone + (1 if b == 0 else 0), 0, 3)
			col = DEEP_REDS[step_tone] if odd else REDS[step_tone]
		var m1 := (a1 + b1) * 0.5
		if b == 1:
			m1 = m1.lerp((a0 + b0) * 0.5, 0.2)  # Cloth curves in between the ribs.
		var pts := PackedVector2Array([a0, a1, m1, b1, b0])
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(),
				PackedInt32Array([0, 1, 2, 0, 2, 4, 4, 2, 3]), pts, PackedColorArray([col]))


## The far side of the canopy, drawn behind the duck while it sits in it like a boat.
func draw_far_side(on: CanvasItem) -> void:
	if not boat:
		return
	var n := Vector2.from_angle(angle)
	for i in RIBS:
		if sin(spin + (i + 0.5) * TAU / RIBS) < 0.0:
			_panel(i, n, n.orthogonal(), n * (SHAFT + extend), true, on)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, flat))
	var n := Vector2.from_angle(angle)
	var side := n.orthogonal()
	# The handle stays in the duck's wing. A long thrust stretches the shaft instead.
	var base := n * minf(extend, 4.0)
	var apex := n * (SHAFT + extend)
	if hook > 0.0:
		var f := smoothstep(0.0, 1.0, hook)
		var far := base.lerp(hook_at, f)
		n = Vector2.from_angle(lerp_angle(angle, (-hook_at).angle(), f))
		side = n.orthogonal()
		# However far away it is, it ends in the wing.
		base = far
		apex = (n * SHAFT).lerp(n * 3.5, f) + side * sin(_time * 71.0) * 0.7 * strain * f
	for i in RIBS:
		if not boat and sin(spin + (i + 0.5) * TAU / RIBS) < 0.0:
			_panel(i, n, side, apex, not flipped)
	# Handle: a hook, a grip, a thin shaft and a blunt metal point.
	var grip := Color("#33434c")
	if hook > 0.0:
		_draw_hook(base, n, side)
	elif open > 0.3 or extend > 1.0:  # Tucked under the wing when it is just being carried.
		var hook := base - n * 4.0
		draw_line(hook, hook - side * 3.0 - n * 1.5, grip, 2.0)
		draw_line(hook - side * 4.0 - n * 0.5, hook - side * 4.0 + n * 2.0, grip, 2.0)
		draw_line(hook, base + n * 3.0, grip, 2.0)
	draw_line(base + n * 3.0, apex, Color("#c9d3d0"), 1.0)
	for i in RIBS:
		if sin(spin + (i + 0.5) * TAU / RIBS) >= 0.0:
			_panel(i, n, side, apex, flipped)
	draw_line(apex - n, apex + n * 4.0, Color("#f4f7ee"), 1.5)
	if wet > 0.05 and open > 0.4 and not flipped and not boat:  # Black threads that run down to the end of every rib.
		for i in RIBS:
			if sin(spin + i * TAU / RIBS) < -0.2:
				continue
			for k in 2:
				var f := fposmod(_time * 1.35 + i * 0.37 + k * 0.5, 1.0)
				if fposmod(i * 0.61 + k * 0.43, 1.0) < wet:
					draw_line(_rib_point(i, maxf(0.0, f - 0.22), n, side, apex), _rib_point(i, f, n, side, apex), Color("#0b1013"), 1.0)
	if tension > 0:
		for i in RIBS:
			var p := _rib_point(i, 1.0, n, side, apex)
			var hot := Color("#fff2b0") if (int(_time * 24.0) + i) % 3 else Color("#ffb52e")
			if i % 3 < tension:
				draw_rect(Rect2(p.round() - Vector2.ONE, Vector2(2, 2)), hot)


## The curved handle, turned forwards. Its open end is what holds on to things.
func _draw_hook(base: Vector2, n: Vector2, side: Vector2) -> void:
	var up := side if side.y < 0.0 else -side
	var wood := Color("#5d7079")
	var bend := base + n * 3.0
	draw_line(bend + n * 6.0, bend + up * 3.0 + n * 1.0, wood, 2.0)
	var last := bend + up * 3.0 + n
	for i in 5:  # Over the top and down on the far side.
		var a := i / 4.0 * PI
		var p := bend + up * (3.0 * cos(a)) - n * (4.6 * sin(a) - 1.0)
		draw_line(last, p, wood if i < 3 else wood.lightened(0.2), 2.0)
		last = p
