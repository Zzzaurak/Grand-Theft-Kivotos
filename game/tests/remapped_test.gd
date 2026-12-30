extends "res://tests/campaign_test.gd"

# Replay exactly the same user actions with a different layout in every context.
# Hold and release the same physical key even if a dialog opens between them.
const Keys = preload("res://src/input/Bindings.gd")
var pressed := {}

func run():
	for scope in Keys.SCOPES:
		var codes: Array = app.keys.definitions[scope].keys().filter(func(c): return c>0)
		for i in range(1,codes.size(),2):
			check(app.keys.assign(scope,codes[i],codes[i-1]),"alternate layout "+scope)
	check(app.keys.resolve(Keys.FIELD,KEY_W)!=KEY_W,"different driving keys")
	check(app.keys.resolve(Keys.MENU,KEY_ENTER)!=KEY_ENTER,"different menu keys")
	check(app.keys.resolve(Keys.MINI,KEY_A)!=KEY_A,"different note keys")
	print("Playing a second campaign with remapped controls")
	await super()

func emit_key(code: int, state: bool):
	var scope := Keys.FIELD if app.playing else (Keys.MINI if app.screen=="mini" else Keys.MENU)
	if code in app.keys.definitions[Keys.GLOBAL]:
		scope = Keys.GLOBAL
	if state:
		check(app.keys.bindings[scope].has(code),"unregistered input "+Keys.key_name(code)+" in "+scope)
		pressed[code] = app.keys.bindings[scope][code]
	if pressed.has(code):
		super(pressed[code],state)
	if not state:
		pressed.erase(code)
