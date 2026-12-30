extends RefCounted

const District = preload("res://src/world/District.gd")
const Models = preload("res://src/world/Models.gd")
const Wire = preload("res://src/api/Wire.gd")
const GROUPS := ["主线剧情","个人故事","特别挑战","街头事件"]
const ENDINGS := ["chaos","award","together"]
const REQUIREMENTS := {"finalboss":"通关 M24","development":"研发总等级达到 6","personal":"完成 5 个个人故事",
	"tapes":"收集 5 张黄金卡带","cooperation":"四项研发各达到 1 级并完成 M23"}
const ROUTES := {"standard":"标准行动","quiet":"A  ·  智取成功","loud":"B  ·  正面突破","diverted":"A → B  ·  临场改线"}
const CHAPTERS := ["序章   测试版开机","第一章   晴空街区","第二章   深海派对","第三章   审计风暴","第四章   废墟来信","第五章   勇者通关"]
const BADGES := {
	"debut":["首发玩家","完成任意行动"], "faust":["浮士德的同伙","完成支线 F01"],
	"stargazer":["六区星探","通关六区十二星"], "strategist":["临场指挥","同一劫案打出三种路线"],
	"collector":["黄金耳机","集齐黄金卡带"], "producer":["全结局导演","亲自完成三个结局"],
	"investor":["金牌投资人","累计消费 3000 经费"], "legend":["基沃托斯传说","通关全部活动"]
}
const TRACKS := ["story","art","code","test"]
const TRACK_NAMES := ["剧本","美术","程序","测试"]
# Local mission geography. The server still owns access to each district
# and verifies the same sequence of mission stages and rewards.
const OPEN_ROAD := ["m16","m17","m18","m19","m20","m21","b02"]
const CARD := {"m10":"liner","m22":"bridge","m23":"arena","m24":"arena","secret":"arena","arcade":"club","m25":"club"}
const HEISTS := {"m05":["信号灯魔术","正面拦截"],"m10":["女仆潜入","晚宴乱斗"],"m14":["秘密通行","重装突进"]}
const HIGHLIGHTS := {"broadcast":"上热门","showdown":"强敌退场","driver":"极速车手","link":"技能连携","streak":"连击达人"}
var tapes: Array
var names := {
	"Akane":"朱音","Arisu":"爱丽丝","Aru":"阿露","Asuna":"明日奈","Chihiro":"千寻","Eimi":"艾米","Fubuki":"吹雪",
	"Hare":"晴","Haruka":"遥香","Haruna":"羽留奈","Hasumi":"莲见","Hibiki":"响","Himari":"日鞠","Ichika":"一花",
	"JTF Mob":"正义实现部","Kanna":"康娜","Karin":"花凛","Kasumi":"霞","Kayoko":"佳代子","Kei (Prototype)":"凯伊 · 离线",
	"Kei":"凯伊","Kirino":"桐乃","Kisaki":"妃咲","Kotama":"小玉","Kotori":"琴里","Koyuki":"小雪","Maki":"真纪",
	"Malkuth (Raid)":"玛尔库特","Megu":"惠","Midori":"小绿","Mina":"美奈","Miyako":"宫子","Miyu":"美游",
	"Moe":"萌绘","Momoi":"小桃","Mutsuki":"睦月","Neru":"尼禄","Noa":"诺亚","Rio":"莉央","Rumi":"瑠美",
	"Saki":"咲希","Sena":"濑名","Serina":"芹娜","Shiroko (Riding)":"白子","Shiroko Terror (Boss)":"白子＊恐怖",
	"Hifumi":"日富美","Serika":"芹香","Shiroko":"白子","Toki (Battle)":"时","Trinity Mob":"圣三一学生","Tsurugi":"鹤城","Utaha":"歌原",
	"Wakamo":"若藻","Yuuka":"优香","Yuzu":"柚子"
}
var contract: Dictionary
var story: Dictionary
var games := {}
var props: Array
var furniture := []
var districts := {}
var edition := 1

func _init() -> void:
	contract = Wire.read(JSON.parse_string(FileAccess.get_file_as_string("res://data/contract.json")))
	edition = contract.version
	tapes = JSON.parse_string(FileAccess.get_file_as_string("res://data/tapes.json"))
	story = Wire.read(JSON.parse_string(FileAccess.get_file_as_string("res://data/episodes.json")))
	props = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	for node in contract.episodes+contract.heists:
		games[node.id] = node
		districts[node.id] = node.district
	districts["m25"] = "sunny"
	for area in District.ZONES:
		var id: String = "stars-"+area
		games[id] = {"id":id,"district":area,"steps":["stars"]}
		districts[id] = area
		var title: String = District.NAMES[area]+" · 星靶挑战"
		story[id] = {"title":title,"teaser":"在时限内点亮 12 颗星。跑动找角度，连续命中可以获得额外热度。",
			"period":District.ZONES.find(area)%4,"lead":0,"guest":"Momoi","radio":{},
			"open":[["Momoi","今天的直播地点是"+District.NAMES[area]+"！星星藏在十字路口，跑近一点就能看见。"]],
			"close":[["Midori","十二颗全部点亮！回放我已经替你保存好了。"]]}
	for i in 4:
		names[Models.CREW[i]+" (Maid)"] = Models.NAMES[i]
	if FileAccess.file_exists("res://data/decor_names.json"):
		furniture = JSON.parse_string(FileAccess.get_file_as_string("res://data/decor_names.json"))

func chapter(id: String) -> String:
	if id.begins_with("m"):
		return CHAPTERS[ceili(int(id.substr(1))/5.0)]
	return GROUPS[group(id)]

func group(id: String) -> int:
	if id.begins_with("m"):
		return 0
	if id.begins_with("b"):
		return 1
	return 3 if id.length()==3 and id.begins_with("e") else 2

func code(id: String) -> String:
	if id.begins_with("stars-"):
		return "S0"+str(District.ZONES.find(districts[id])+1)
	return {"faust":"F01","arcade":"A01","cycle":"R01","drift":"R02","escort":"R03","secret":"EX"}.get(id,id.to_upper())

func key(plan: Dictionary) -> String:
	if plan.has("Premiere"):
		return "m25"
	if plan.has("StarTrial"):
		return "stars-"+plan.StarTrial.district
	return plan.values()[0].mission

func zone(id: String) -> String:
	return CARD.get(id,districts[id])

func reason(block: Dictionary) -> String:
	if block.has("Previous"):
		return "先完成 "+block.Previous.key.to_upper()+"  "+story[block.Previous.key].title
	if block.has("Region"):
		return "开放"+District.NAMES[block.Region.district]
	if block.has("Away"):
		return "等待凯伊在 M20 后归队"
	if block.has("CloutRequired"):
		return "热度达到 "+str(block.CloutRequired.minimum)
	if block.has("Tapes"):
		return "收集 "+str(block.Tapes.required)+" 张黄金卡带"
	return "尚未开放"

func find_entry(board: Dictionary, id: String) -> Dictionary:
	for entry in board.entries:
		if entry.key==id:
			return entry
	return {}

func available(board: Dictionary, id: String) -> bool:
	return find_entry(board,id).get("choice",{}).has("Available")

func recommended(board: Dictionary) -> String:
	for entry in board.entries:
		if group(entry.key)==0 and not board.history.cleared.has(entry.key) and entry.choice.has("Available"):
			return entry.key
	return "m25"

func title(id: String) -> String:
	return story[id].title if story.has(id) else id
