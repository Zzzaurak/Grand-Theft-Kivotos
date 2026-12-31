extends RefCounted
## Local gameplay only. The server still owns slots, run identity, rewards and
## revisions. A guest transfer can change the slot number but not the save ID.
const FORMAT := 1
const LIMIT := 1024*1024

static func path(session) -> String:
	return session.profile.path.get_basename()+"-resume-"+str(session.save_id).sha256_text()+".bin"

static func _identity(session) -> Array:
	var active = session.board.get("active")
	return [FORMAT,session.save_id,session.revision,active.id if active else "",active.version if active else 0]

static func _digest(data: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(data)
	return hash.finish()

static func save(session, state: Dictionary) -> bool:
	var file := path(session)
	var tmp := file+".tmp"
	var data := var_to_bytes([_identity(session),state])
	if data.is_empty() or data.size()>LIMIT: return false
	var stream := FileAccess.open(tmp,FileAccess.WRITE)
	if not stream: return false
	stream.store_buffer(_digest(data))
	stream.store_buffer(data)
	stream.flush()
	var ok := stream.get_error()==OK
	stream.close()
	if ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(file))==OK:
		return true
	DirAccess.remove_absolute(tmp)
	return false

static func read(session) -> Dictionary:
	var file := path(session)
	if not FileAccess.file_exists(file): return {}
	var stream := FileAccess.open(file,FileAccess.READ)
	if not stream or stream.get_length()<=32 or stream.get_length()>LIMIT+32: return {}
	var digest := stream.get_buffer(32)
	var data := stream.get_buffer(stream.get_length()-32)
	if _digest(data)!=digest: return {}
	# The non-object decoder cannot instantiate scripts or scene resources.
	var entry = bytes_to_var(data)
	if not entry is Array or entry.size()!=2 or entry[0]!=_identity(session) or not entry[1] is Dictionary:
		return {}
	return entry[1]

static func clear(session) -> void:
	if not session.save_id: return
	var file := path(session)
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
