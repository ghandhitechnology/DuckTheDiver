extends RefCounted
## Friends are plain and glow softly. Whatever is dangerous never does.

var t: SceneTree


func _glows() -> Array[Node]:
	return t.room.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is FriendGlow)


func test_friends_the_duck_glows_less_when_it_is_hurt() -> void:
	await t.enter("reeds", 300, 290)
	await t.wait(3.0)
	var well: float = t.duck.aura._now
	t.check("it glows", well > 0.9, well)
	t.duck.hp = 1
	await t.wait(3.0)
	t.check("and less when it is nearly dead", t.duck.aura._now < well - 0.3, t.duck.aura._now)
	t.check("in the middle of the duck", t.duck.aura.places.call()[0][0].distance_to(t.duck.center()) < 1.0)


func test_friends_no_enemy_ever_glows() -> void:
	t.game.done["hatched"] = true
	for file: String in ["reeds", "fish_ponds", "heron_water", "long_throat", "washing_lines", "supermarket"]:
		await t.enter(file, 300, 200, true)
		var others := _glows().filter(func(n: Node) -> bool: return n != t.duck.aura)
		t.check("only the duck glows in " + file, others.is_empty(), others)


func test_friends_the_dog_glows_by_how_he_feels() -> void:
	await t._fresh()
	var dog := StopDogBody.new()
	t.room.add_child(dog)
	dog.settle("sit")
	var light := func() -> float: return (dog.rig.material as ShaderMaterial).get_shader_parameter("glow")
	dog.sad = 0.0
	await t.wait(4.0)
	var glad: float = light.call()
	dog.sad = 1.0
	await t.wait(4.0)
	var sad: float = light.call()
	t.check("he glows when he is glad, and less in pain", glad > 0.85 and sad > 0.3 and sad < glad - 0.3, [glad, sad])
	dog.ink = 1.0
	await t.wait(4.0)
	t.check("his shadow doesn't glow", light.call() < 0.05, light.call())
	dog.queue_free()


func test_friends_the_glow_leaves_with_the_hatchling() -> void:
	t.game.reset()
	t.game.done.clear()
	await t._fresh("res://scenes/warm_place.tscn")
	await t.wait(0.3)
	t.check("the hatchling has its own", _glows().size() == 2, _glows().size())
	Input.action_press("eat")
	await t.wait(1.7)
	Input.action_release("eat")
	await t.wait(1.5)
	t.check("afterwards there is only yours", _glows().size() == 1 and _glows()[0] == t.duck.aura, _glows().size())
	t.check("and it is on", t.duck.aura.is_visible_in_tree() and t.duck.aura._now > 0.5, t.duck.aura._now)
