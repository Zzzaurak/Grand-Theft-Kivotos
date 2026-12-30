extends Node

const Wire = preload("res://src/api/Wire.gd")
var base := "http://127.0.0.1:" + (OS.get_environment("KIVOTOS_PORT") if OS.has_environment("KIVOTOS_PORT") else "8096")

func post(path: String, body: Dictionary, token: String) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	# Shader compilation can stall the first few frames on a new installation.
	http.use_threads = true
	http.timeout = 24.0 if path.ends_with("/createguest") or path.ends_with("/listslots") else 9.0
	var headers := PackedStringArray(["Content-Type: application/json"])
	if token:
		headers.append("Authorization: Bearer " + token)
	var result := http.request(base + path, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if result != OK:
		http.queue_free()
		return {"ok":false, "code":"offline", "error":"未能连接本机游戏服务。"}
	var reply: Array = await http.request_completed
	http.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS:
		print("Local transport incomplete ",path," (",reply[0],")")
		return {"ok":false, "code":"offline", "error":"连接中断。请检查游戏启动器，再试一次。"}
	var parsed = JSON.parse_string(reply[3].get_string_from_utf8())
	if reply[1] == 200 and parsed != null:
		return {"ok":true, "value":Wire.read(parsed)}
	if parsed is Dictionary:
		return {"ok":false, "code":parsed.get("code","servererror"), "error":parsed.get("message","没有完成请求。")}
	return {"ok":false, "code":"servererror", "error":"游戏服务没有返回有效数据。"}
