class_name ArcadeRequest
extends RefCounted

func route() -> String:
	var script: Script = get_script()
	var service := script.resource_path.get_base_dir().get_file()
	var action := String(script.get_global_name()).trim_suffix("Message").to_lower()
	return "/api/%s/%s" % [service, action]

static func box(value) -> Dictionary:
	return {"value": value}

func payload() -> Dictionary:
	return {}

func send(session: Node) -> Dictionary:
	return await session.send_request(route(), payload())
