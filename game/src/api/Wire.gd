extends RefCounted

# Single-field Scala value objects keep derived codecs. Unwrap only on the transport boundary.
static func read(value):
	if value is Dictionary:
		if value.size() == 1 and value.has("value"):
			return read(value.value)
		var result := {}
		for key in value:
			result[key] = read(value[key])
		return result
	if value is Array:
		return value.map(read)
	if value is float and value == floor(value):
		return int(value)
	return value

static func command_id() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 15) | 64
	bytes[8] = (bytes[8] & 63) | 128
	var hex := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [hex.left(8), hex.substr(8,4), hex.substr(12,4), hex.substr(16,4), hex.right(12)]

static func stamp(save_id: String, revision: int) -> Dictionary:
	return {"saveId":{"value":save_id}, "baseRevision":{"value":revision}, "commandId":{"value":command_id()}}
