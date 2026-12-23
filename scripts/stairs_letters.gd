class_name StairsLetters
extends Litter
## Post for people who left thirty years ago. It is stuffed into the letter boxes, and it comes fluttering
## out when somebody runs past under them or shoves the air. After that it lies around like leaves.
##
## Its position is on the floor, under the left end of the boxes.

const PAPER: Array[Color] = [Color("#c4c3bf"), Color("#d6d3cb"), Color("#d5b875"), Color("#abacae"), Color("#b2cbc4")]

const BOXES := preload("res://art/f_post.png")
const TOP := 108.0  ## The boxes hang this high.

var _rustle := 0.0


func _ready() -> void:
	super()
	var r := RandomNumberGenerator.new()
	r.seed = random_seed + 5
	for i in count:  # Sticking out of the slots, four in a row.
		_p[i] = Vector2(13.0 + (i * 7 % 4) * 21.0 + r.randf_range(-3, 3), -TOP + 11.0 + (i % 3) * 18.0).round()
		_a[i] = r.randf_range(-0.4, 0.4)


func _wake(i: int, push: Vector2) -> void:
	if _still[i] and _rustle <= 0.0:
		_rustle = 0.35
		Game.sfx_at("stairs_letters", to_global(_p[i]), -8.0, 0.15)
	super(i, push)


func _process(dt: float) -> void:
	_rustle -= dt
	super(dt)


func _draw() -> void:
	draw_texture(BOXES, Vector2(0, -TOP))
	for i in _p.size():
		var flat := absf(sin(_a[i])) if not _still[i] else (0.35 if _p[i].y >= 0.0 else 0.8)
		draw_set_transform(_p[i].round() + Vector2(0, -1), sin(_a[i] * 0.7) * 0.6 if _p[i].y < 0.0 else 0.0)
		var tall := maxf(1.0, roundf(5.0 * flat))
		draw_rect(Rect2(-4, -tall, 8, tall), PAPER[i % PAPER.size()])
		draw_rect(Rect2(-4, -1, 8, 1), Color("#666b78"))
		if tall > 3.0:
			draw_rect(Rect2(1, -tall + 1, 2, 1), Color("#86707a"))
	draw_set_transform(Vector2.ZERO)
