extends RefCounted

# A scripted, local student radio show. Story dialogue always has priority.
const STATIONS := [
	["88.8 FM", "像素晴空", "ride"],
	["94.5 FM", "克洛诺斯新闻急报", "city"],
	["101.2 FM", "研讨会财务广播", "home"],
	["104.0 FM", "UZ-Wave", "rain"],
	["107.7 FM", "8-Bit 勇者交响团", "core"],
	["99.9 FM", "便利屋 68 午夜热线", "beach"],
	["OFF", "关闭电台", "off"]
]
const HEADLINES := {
	"driver":["#今日车神","谁把放学路开成竞速场了？","副驾连奶茶都没洒，求教程！"],
	"showdown":["#名场面","刚才那个谢幕太有排面了。","校园祭缺一个压轴节目，来吗？"],
	"broadcast":["#正在直播","在现场！小桃又举起自拍杆了。","终于等到游戏开发部更新啦！"],
	"link":["#完美配合","这五个人是共用一个手柄吗？","谁看清了？我要倒回去再看一遍。"],
	"streak":["#连击挑战","我宣布今天的冠军已经产生。","原来这台街机还能这么玩！"]
}
var station := 0
var cue := 5.0
var edition := 0
var queued := ""
var deadline := -1.0
var trending := ""
var comment := ""
var remaining := 0.0
var presenter := false
var previous := ""

func announce(w) -> void:
	station = posmod(station+1,STATIONS.size())
	cue = .28
	edition = 0
	if presenter:
		w.radio_time = 0.0
		presenter = false
	w.music_station()
	w.notice("%s    ·    %s"%[STATIONS[station][0],STATIONS[station][1]],2.63)

func schedule(event: String) -> void:
	if not HEADLINES.has(event) or event==previous and deadline<0:
		return
	if deadline<0:
		deadline = 30
	queued = event

func tick(w, dt: float) -> void:
	remaining = maxf(0,remaining-dt)
	if deadline>=0:
		deadline -= dt
		if deadline<=0:
			deadline = -1
			var post: Array = HEADLINES[queued]
			trending = post[0]
			comment = post[1+int(w.elapsed/13.0)%2]
			previous = queued
			remaining = 5.8
	if not w.rides.mounted() or station==STATIONS.size()-1:
		if presenter:
			w.radio_time = 0
			presenter = false
		cue = 3.8
		return
	if w.radio_time>0 or w.mission.active and w.mission.key!="cycle":
		return
	cue -= dt
	if cue<=0:
		w.say(_line(w),4.6)
		presenter = true
		cue = 18.4
		edition += 1

func _line(w) -> Array:
	var area: String = w.zone.NAMES[w.zone.id]
	var stars: int = w.patrol.stars
	var hero: String = w.crew.active.data.name
	var song: int = edition%3
	match station:
		0:
			return [["Momoi","路过"+area+"的朋友，跟着鼓点按一下喇叭吧！"],
				["Midori","今天的点歌来自"+hero+"。放心，没有插播姐姐的招新广告。"],
				["Momoi","游戏开发部招新啦！喂，小绿，别把音量调小呀！"]][song]
		1:
			var speed := roundi(absf(w.rides.current.speed)*3.6)
			if stars>0:
				return ["Kirino","新闻快报，"+area+"出现"+str(stars)+"星热搜。请围观同学给镜头让条路！"]
			var headline: String = hero+"正以时速"+str(speed)+"公里路过"+area+"。" if speed>0 else hero+"把车停在了"+area+"，似乎在等本台开始报道。"
			return [["Fubuki","本台刚刚收到线报，"+headline],
				["Kirino","交通广播提醒您，请跟随金色箭头，不要跟着甜甜圈走。"],
				["Fubuki","那下一条新闻呢？等等，刚才谁说甜甜圈？"]][song]
		2:
			var cash: int = w.session.workshop.studio.cash
			return [["Noa","财务午报，游戏开发部可用经费 "+str(cash)+"。零食申请暂未通过。"],
				["Yuuka","谁把「一次完美漂移」写进了设备折旧说明？"],
				["Noa","收到新的报销申请，一只二号手柄。嗯，这张我替你们签了。"]][song]
		3:
			var left: int = 10-w.session.board.history.tapes.size()
			if left<=0:
				return ["Yuzu","十张卡带，刚好装满一整盒。最后一首记得戴耳机听。"]
			return [["Yuzu","这里是 UZ-Wave。还有 "+str(left)+" 张卡带没找到，地图上的金色光点可以导航。"],
				["Yuzu","刚才那段贝斯，是柜门合上的声音。采样了十六次……"],
				["Yuzu","下回有人问起这档电台，就说主持人是机柜里的小精灵。"]][song]
		4:
			return [["Arisu","哒哒哒哒，哒哒哒！勇者一行到达了"+area+"！"],
				["Midori","爱丽丝，刚才那段是片尾曲，你把结局哼出来了。"],
				["Arisu","没关系，勇者可以读档。接下来是村庄的音乐！"]][song]
		_:
			return [["Aru","午夜热线，委托请按一，商业合作请按二，听我笑请按……"],
				["Mutsuki","刚才那通是外卖员。他说拉面已经在门口放凉了哦。"],
				["Aru","不要把私人通话接到广播里啊，睦月！"]][song]
