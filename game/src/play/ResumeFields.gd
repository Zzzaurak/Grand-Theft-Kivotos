extends RefCounted
## The allowlists belong to the game. Never derive property names from a save.
static func capture(source, fields: Array) -> Dictionary:
	var result := {}
	for key in fields:
		result[key]=source.get(key)
	return result.duplicate(true)

static func restore(target, fields: Array, state: Dictionary) -> void:
	for key in fields:
		if state.has(key):
			target.set(key,state[key])
