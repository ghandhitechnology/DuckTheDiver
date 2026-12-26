extends RefCounted
## The Good Boy must stay one soft body: whole, in one piece, and without jumps, in everything he does.

var t: SceneTree
var _was := {}


## Looks at the lines he is drawn from. Returns what is wrong, or nothing.
func _wrong(body: StopDogBody) -> String:
	var p := body.picture
	if p._parts.size() < 11 or p._parts.size() > DogPicture.MOST_PARTS or p._joints.size() > DogPicture.MOST_JOINTS:
		return "%d parts, %d joints" % [p._parts.size(), p._joints.size()]
	var room := Rect2(-DogPicture.FEET, DogPicture.SIZE)
	for j in p._joints:
		if not is_finite(j.x) or not is_finite(j.y) or j.z < 2.0:
			return "a joint at %s" % j
		if not room.grow(-j.z - 1.0).has_point(Vector2(j.x, minf(j.y, room.end.y - j.z - 2.0))):
			return "cut off at %s" % j
	for i in p._parts.size():
		var part := p._parts[i]
		var long := 0.0
		for k in range(int(part.x), int(part.y)):
			long += Vector2(p._joints[k].x, p._joints[k].y).distance_to(Vector2(p._joints[k + 1].x, p._joints[k + 1].y))
		if long > 126.0:
			return "part %d has stretched to %.0f" % [i, long]
		if i == 0 or int(part.z) >= DogPicture.JAW:
			continue
		var root := p._joints[int(part.x)]  # Everything else grows out of his back.
		var near := INF
		for k in range(int(p._parts[0].x), int(p._parts[0].y) + 1):
			near = minf(near, Vector2(root.x, root.y).distance_to(Vector2(p._joints[k].x, p._joints[k].y)) - p._joints[k].z)
		if near > 3.0:
			return "part %d is %.0f away from him" % [i, near]
	return ""


## The furthest any joint has moved since the last look, apart from where he stands.
func _moved(body: StopDogBody) -> float:
	var most := 0.0
	var now := body.picture._joints
	if _was.has(body) and _was[body].size() == now.size():
		for i in now.size():
			var a: Vector4 = _was[body][i]
			most = maxf(most, Vector2(a.x, a.y).distance_to(Vector2(now[i].x, now[i].y)))
	_was[body] = now.duplicate()
	return most


func test_dog_shape_in_every_move() -> void:
	await t.enter("last_stop", 1330, 298)
	var dog: GoodBoy = t.room.boss
	t.duck.invuln = 9999.0
	dog.wake()
	var bad := {}
	for s: String in ["SIT", "BOUND", "FETCH", "SHAKE", "DIG", "HOWL", "RUN", "REEL", "TOTTER", "DOWN", "RISE", "GIVE", "BARE", "HEAR"]:
		if s in ["BOUND", "FETCH", "SHAKE", "DIG", "HOWL", "RUN"]:
			dog.attack(dog.S[s])
		elif s != "SIT":
			dog._go(dog.S[s])
		for i in 170:
			await t.physics_frame
			dog.body._lines()
			var w := _wrong(dog.body)
			if w != "":
				bad[s] = w
	t.check("he is whole in everything he does", bad.is_empty(), bad)


func test_dog_shape_poses_and_turns() -> void:
	await t.enter("last_stop", 300, 298)
	var body := StopDogBody.new()
	body.position = Vector2(300, 300)
	t.room.add_child(body)
	body.settle("stand")
	var bad := {}
	var jump := {}
	seed(11)
	for turn in 60:
		var name: String = StopDogBody.POSES.keys().pick_random()
		body.pose(name)
		body.dir = [-1, 1].pick_random()
		body.turned = [1.0, 0.0, -1.0].pick_random()
		body.jaw = [0.0, 1.0].pick_random()
		body.tilt = randf_range(-0.5, 0.5)
		body.tremble = [0.0, 0.0, 1.0].pick_random()
		body.shaking = [0.0, 0.0, 1.0].pick_random()
		body.vx = [0.0, 0.0, 90.0, -90.0].pick_random()
		_was.clear()
		for i in 60:
			body.step(1.0 / 120.0)
			body._lines()
			var w := _wrong(body)
			if w != "":
				bad[name] = w
			var far := _moved(body)
			if far > 28.0:  # The tip of his tail is that fast. A knee that flips over is much faster.
				jump[name] = "%.0f px at once, turning %.2f" % [far, body._turning]
	t.check("whole in every pose, whichever way he turns", bad.is_empty(), bad)
	t.check("and nothing jumps", jump.is_empty(), jump)


## Half way round he looks at you, with an ear on each side, and never lies flat.
func test_dog_shape_turns_past_you() -> void:
	await t.enter("last_stop", 300, 298)
	var body := StopDogBody.new()
	body.position = Vector2(300, 300)
	t.room.add_child(body)
	body.settle("stand")
	body.dir = -1
	var ways: Array[float] = []
	var narrow := INF
	for i in 60:
		body.step(1.0 / 120.0)
		body._lines()
		ways.append(body.ahead())
		var box := Rect2(body.picture._joints[0].x, body.picture._joints[0].y, 0, 0)
		for j in body.picture._joints:
			box = box.expand(Vector2(j.x - j.z, j.y - j.z)).expand(Vector2(j.x + j.z, j.y + j.z))
		narrow = minf(narrow, box.size.x)
	t.check("his nose goes from right to left", ways[0] > 0.8 and ways[-1] < -0.99, [ways[0], ways[-1]])
	t.check("past you", ways.any(func(w: float) -> bool: return absf(w) < 0.25))
	t.check("and he keeps his width", narrow > 48.0, narrow)
