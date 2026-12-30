extends Node

const Wire = preload("res://src/api/Wire.gd")
const Transport = preload("res://src/api/Transport.gd")
const LocalProfile = preload("res://src/api/LocalProfile.gd")
var http := Transport.new()
var profile := LocalProfile.new()
var career_card := {}
var slots := []
var account := {"role":"guest","name":null,"invulnerable":false,"oneShot":false}
var slot := 0
var save_id := ""
var revision := 0
var board := {}
var workshop := {}
var busy := false
var requests := 0

func _ready() -> void:
	add_child(http)

func send_request(route: String, body: Dictionary) -> Dictionary:
	if busy:
		return {"ok":false, "code":"busy", "error":"还在同步上一次操作。"}
	if body.has("stamp"):
		if not profile.pending.is_empty():
			return {"ok":false, "code":"pending", "error":"请先确认上一次操作。"}
		profile.pending = {"path":route, "body":body.duplicate(true)}
		if not profile.store():
			profile.pending.clear()
			return {"ok":false, "code":"storage", "error":"无法保存未确认的操作，请检查磁盘空间。"}
		return await retry_pending()
	return await _send(route, body)

func _send(route: String, body: Dictionary) -> Dictionary:
	busy = true
	requests += 1
	var reply: Dictionary = await http.post(route, body, profile.token)
	busy = false
	return reply

func retry_pending() -> Dictionary:
	if busy:
		return {"ok":false, "code":"busy", "error":"正在同步。"}
	if profile.pending.is_empty():
		return {"ok":true}
	var order: Dictionary = profile.pending
	var reply: Dictionary = await _send(order.path, order.body)
	if reply.ok:
		if order.body.stamp.saveId.value == save_id:
			revision = maxi(revision, int(reply.value.revision))
	if reply.ok or reply.code not in ["offline","servererror","authrequired"]:
		profile.pending = {}
		profile.store()
	return reply

func read_career() -> Dictionary:
	var result := await GetCareerMessage.new().send(self)
	if result.ok:
		career_card = result.value.card
	return result

func save_card(hero: String, badge: String) -> Dictionary:
	var result := await SaveCareerCardMessage.new(hero,badge).send(self)
	if result.ok:
		career_card = result.value
	return result

func connect_guest() -> Dictionary:
	career_card = {}
	if profile.damaged:
		return {"ok":false,"code":"authrequired","error":"本机玩家证文件不可读。"}
	if not profile.token:
		var result: Dictionary = await CreateGuestMessage.new().send(self)
		if not result.ok:
			return result
		profile.token = result.value.token
		if not profile.store():
			return {"ok":false,"code":"storage","error":"无法保存玩家证，请检查磁盘空间。"}
	if not profile.pending.is_empty():
		var confirm := await retry_pending()
		if not confirm.ok:
			return confirm
	var identity: Dictionary = await GetAccountMessage.new().send(self)
	if not identity.ok:
		return identity
	account = identity.value
	var fetched: Dictionary = await ListSlotsMessage.new().send(self)
	if fetched.ok:
		slots = fetched.value
	return fetched

func authenticate(username: String, password: String, register: bool, bring: bool) -> Dictionary:
	if profile.pending or account.role!="guest":
		return {"ok":false,"error":"请先同步游客存档。"}
	var message: ArcadeRequest
	if register:
		message = RegisterAccountMessage.new(username,password)
	else:
		message = LoginMessage.new(username,password,bring)
	var result := await message.send(self)
	if not result.ok:
		return result
	var preferred := ""
	for row in slots:
		if row.slot==profile.last_slot:
			preferred = row.saveId
	if not register and not bring:
		profile.parked_guest = profile.token
		profile.parked_slot = profile.last_slot
	slots = result.value.slots
	career_card = {}
	account = result.value.profile
	profile.token = result.value.token
	profile.last_slot = 1 if slots.is_empty() else int(slots.front().slot)
	for row in slots:
		if row.saveId==preferred:
			profile.last_slot = row.slot
	if not profile.store():
		return {"ok":false,"code":"storage","error":"账号已连接，玩家证写入失败。请检查磁盘空间。"}
	return {"ok":true}

func change_password(current: String, replacement: String) -> Dictionary:
	if profile.pending or account.role=="guest":
		return {"ok":false,"error":"请先登录并同步存档。"}
	# Credentials never enter the persistent save-command retry queue.
	var result := await ChangePasswordMessage.new(current,replacement).send(self)
	if not result.ok:
		return result
	profile.token = result.value.token
	account = result.value.profile
	slots = result.value.slots
	if not profile.store():
		return {"ok":false,"code":"storage","error":"改密成功，但玩家证未写入磁盘。下次请用新密码登录。"}
	return {"ok":true}

func logout() -> Dictionary:
	if profile.pending:
		return {"ok":false,"error":"请先同步未确认的操作。"}
	var reply: Dictionary = await LogoutMessage.new().send(self)
	if not reply.ok:
		return reply
	profile.token = profile.parked_guest
	profile.last_slot = profile.parked_slot
	profile.parked_guest = ""
	profile.parked_slot = 1
	slots = []
	account = {"role":"guest","name":null,"invulnerable":false,"oneShot":false}
	if profile.token and not profile.store():
		return {"ok":false,"code":"storage","error":"无法恢复游客玩家证。"}
	return await connect_guest()

func set_assists(invulnerable: bool, one_shot: bool) -> Dictionary:
	var result: Dictionary = await SetAssistsMessage.new(invulnerable,one_shot).send(self)
	if result.ok:
		account = result.value
	return result

func open_slot(index: int) -> Dictionary:
	var result: Dictionary = await OpenSlotMessage.new(index).send(self)
	if not result.ok:
		return result
	slot = index
	if not slots.any(func(row):return row.slot==index):
		slots.append(result.value)
	save_id = result.value.saveId
	revision = result.value.revision
	profile.last_slot = slot
	profile.store()
	return await refresh()

func refresh() -> Dictionary:
	# Two pages can be read separately. Never join views from different revisions.
	for attempt in 3:
		var missions: Dictionary = await GetBoardMessage.new(save_id).send(self)
		if not missions.ok:
			return missions
		var studio: Dictionary = await GetStudioMessage.new(save_id).send(self)
		if not studio.ok:
			return studio
		if studio.value.revision == missions.value.revision:
			board = missions.value
			workshop = studio.value
			revision = board.revision
			return {"ok":true}
	return {"ok":false, "code":"stalesave", "error":"另一个窗口正在操作这个存档。"}

func stamp() -> Dictionary:
	return Wire.stamp(save_id, revision)

func start_run(choice: Dictionary, edition: int) -> Dictionary:
	var result: Dictionary = await StartRunMessage.new(stamp(), choice, edition).send(self)
	if result.ok:
		board.active = result.value.run
	return result

func abandon() -> Dictionary:
	var result: Dictionary = await AbandonRunMessage.new(stamp(), board.active.id).send(self)
	if result.ok:
		board.active = null
	return result

func finish(report: Dictionary, highlights: Array) -> Dictionary:
	var result: Dictionary = await FinishRunMessage.new(stamp(), board.active.id, report, highlights).send(self)
	if result.ok:
		board.active = null
		workshop.studio = result.value.update.studio
	return result

func invest(track: String) -> Dictionary:
	return await InvestDevelopmentMessage.new(stamp(), track).send(self)

func decorate(position: String, item_id: int) -> Dictionary:
	return await DecorateMessage.new(stamp(), position, item_id).send(self)

func fit_livery(vehicle: String, livery: String, purchase: bool) -> Dictionary:
	return await FitLiveryMessage.new(stamp(), vehicle, livery, purchase).send(self)

func find_tape(tape_id: int) -> Dictionary:
	var result: Dictionary = await CollectTapeMessage.new(stamp(), tape_id).send(self)
	if result.ok:
		board.history.tapes.append(tape_id)
		workshop.studio = result.value.update.studio
	return result
