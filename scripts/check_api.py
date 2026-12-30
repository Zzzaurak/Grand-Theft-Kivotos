"""Run against the isolated test server. Creates new guests and never edits an existing player's saves."""
import concurrent.futures
import json
import os
import subprocess
import uuid
from urllib.error import HTTPError
from urllib.request import ProxyHandler, Request, build_opener

import db
from toolchain import pg_tool

BASE = os.environ.get("KIVOTOS_TEST_API", "http://127.0.0.1:18096")
# The integration service is local even if the development machine uses an HTTP proxy.
LOCAL_HTTP = build_opener(ProxyHandler({}))
BOOK = json.loads((db.ROOT / "content/contract.json").read_text(encoding="utf-8"))
EPISODES = {row["id"]: row for row in BOOK["episodes"]}
HEISTS = {row["id"]: row for row in BOOK["heists"]}


def box(value):
    return {"value": value}


def post(route, token="", data=None, expected=200):
    req = Request(BASE + "/api/" + route, json.dumps(data or {}).encode(),
                  {"Content-Type": "application/json", "Authorization": "Bearer " + token})
    try:
        with LOCAL_HTTP.open(req, timeout=12) as res:
            status, body = res.status, json.load(res)
    except HTTPError as exc:
        status, body = exc.code, json.load(exc)
    assert status == expected, (route, status, expected, body)
    return body


class Player:
    def __init__(self):
        self.token = post("PlayerService/createguest")["token"]["value"]
        opened = post("PlayerService/openslot", self.token, {"slot": box(1)})
        self.save = opened["saveId"]
        self.revision = opened["revision"]["value"]

    def read(self, route):
        return post(route, self.token, {"saveId": self.save})

    def board(self):
        return self.read("MissionService/getboard")

    def studio(self):
        return self.read("StudioService/getstudio")

    def change(self, **fields):
        stamp = {"saveId": self.save, "baseRevision": box(self.revision), "commandId": box(str(uuid.uuid4()))}
        return dict(stamp=stamp, **fields)

    def send(self, route, fields, status=200):
        result = post(route, self.token, fields, status)
        if status == 200:
            assert result["revision"]["value"] == self.revision + 1
            self.revision += 1
        return result

    def start(self, choice, status=200):
        request = self.change(choice=choice, version=BOOK["version"])
        return self.send("MissionService/startrun", request, status)

    def complete(self, key, *, way="quiet", ending="chaos"):
        items = self.board()["entries"]
        item = next(i for i in items if i["key"] == key)
        quotes = item["choice"]["Available"]["options"]
        options = [quote["plan"] for quote in quotes]
        plan = options[0]
        if key in HEISTS:
            job = HEISTS[key]
            if way == "loud":
                plan = options[1]
            steps = (job["quiet"][:1] + ["alarm"] + job["loud"] if way == "diverted" else job[way])
            report = {"Stages": {"steps": steps + job["shared"]}}
        elif key.startswith("stars-"):
            report = {"Trial": {"targets": BOOK["stars"]}}
        elif key == "m23":
            report = {"Squad": {"lanes": ["air", "link", "front"]}}
        elif key == "m02":
            report = {"Broadcast": {"targets": BOOK["stars"], "steps": EPISODES[key]["steps"]}}
        elif key == "m25":
            plan = {"Premiere": {"ending": ending}}
            assert plan in options
            report = {"Release": {"ending": ending}}
        else:
            report = {"Stages": {"steps": EPISODES[key]["steps"]}}
        run = self.start(plan)["run"]
        result = self.send("MissionService/finishrun", self.change(runId=run["id"], report=report, highlights=[]))
        assert result["result"]["outcome"]["key"] == key
        quote = quotes[options.index(plan)]
        assert result["result"]["reward"] == quote["diverted" if way == "diverted" else "reward"]
        if key in HEISTS:
            assert result["result"]["outcome"]["route"] == way
        return result


def test_retries():
    player = Player()
    other = Player()
    post("MissionService/getboard", "", {"saveId": player.save}, 401)
    post("MissionService/getboard", other.token, {"saveId": player.save}, 404)
    post("PlayerService/openslot", player.token, {"slot": box(4)}, 400)
    post("StudioService/applyreward", player.token, {}, 404)
    post("MissionService/startrun", player.token, player.change(
        choice={"Standard": {"mission": "made-up"}}, version=box(1)), 400)
    player.start({"Standard": {"mission": "m24"}}, 400)
    player.start({"Premiere": {"ending": "chaos"}}, 400)
    assert player.board()["access"]["districts"] == ["sunny"]
    player.send("StudioService/investdevelopment", player.change(track="story"), 400)
    trial = {"StarTrial": {"district": "sunny"}}
    run = player.start(trial)["run"]
    assert run == player.board()["active"]
    player.start(trial, 409)
    finish = "MissionService/finishrun"
    targets = BOOK["stars"]
    for bad in [targets[:11], targets[:11] + targets[:1], targets[:11] + [box(988)]]:
        player.send(finish, player.change(runId=run["id"], report={"Trial": {"targets": bad}}, highlights=[]), 400)
    player.send(finish, player.change(runId=run["id"], report={"Squad": {"lanes": []}}, highlights=[]), 400)
    valid = player.change(runId=run["id"], report={"Trial": {"targets": targets[::-1]}}, highlights=["link"])
    first = player.send(finish, valid)
    assert first["result"]["first"]
    assert post(finish, player.token, valid) == first
    post(finish, player.token, dict(valid, highlights=["driver"]), 409)
    player.send(finish, player.change(runId=run["id"], report=valid["report"], highlights=[]), 409)
    assert len(player.studio()["recent"]) == 1
    jobs = [player.change(track="code"), player.change(track="art")]

    def concurrent_purchase(order):
        try:
            return post("StudioService/investdevelopment", player.token, order)
        except AssertionError as error:
            assert error.args[0][1] == 409 and error.args[0][3]["code"] == "stalesave", error
            return None

    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        results = list(pool.map(concurrent_purchase, jobs))
    assert results.count(None) == 1
    player.revision += 1
    assert player.studio()["studio"]["cash"] == box(60)
    assert post(finish, player.token, valid) == first
    player.send("StudioService/decorate", player.change(slot="a", item=box(1)))
    player.send("StudioService/decorate", player.change(slot="c", item=box(1)))
    studio = player.studio()["studio"]
    assert studio["cash"] == box(0) and studio["interior"]["displayed"] == [{"item": box(1), "slot": "c"}]
    assert not player.complete("stars-sunny")["result"]["first"]
    print("PASS  authentication, save ownership, invalid inputs, idempotency, concurrent investment and furniture")


def sql(statement):
    return subprocess.check_output([pg_tool("psql"), "-X", "-w", "-h", "127.0.0.1", "-U", db.USER,
        "-p", db.PORT, "-d", "kivotos_test", "-At", "-v", "ON_ERROR_STOP=1", "-c", statement],
        text=True, encoding="utf-8", env=dict(os.environ, PGHOSTADDR="127.0.0.1",
                                            PGCLIENTENCODING="UTF8", PGPASSWORD=db.password()))


def test_rollback():
    # A dummy ledger row with this new test command ID forces the transaction's last INSERT to fail.
    # No production DB access, no triggers or schema changes.
    player = Player()
    run = player.start({"Standard": {"mission": "m00"}})["run"]
    req = player.change(runId=run["id"], report={"Stages": {"steps": EPISODES["m00"]["steps"]}}, highlights=[])
    save = uuid.UUID(player.save["value"])
    cmd = uuid.UUID(req["stamp"]["commandId"]["value"])
    assert sql(f"SELECT count(*) FROM game_saves WHERE save_id='{save}'").strip() == "1"
    sql(f"INSERT INTO ledger_entries(save_id,command_id,reason,cash_change,earned,balance) VALUES ('{save}','{cmd}','replay',0,0,0)")
    player.send("MissionService/finishrun", req, 500)
    after = player.board()
    assert after["revision"] == box(1) and after["active"] == run and not after["history"]["cleared"]
    assert player.studio()["studio"]["cash"] == box(0)
    player.send("MissionService/finishrun", player.change(runId=run["id"], report=req["report"], highlights=[]))
    print("PASS  injected ledger failure rolled back run, first clear, reward, revision and receipt")
    paint = player.change(vehicle="heavy", livery="sakura", purchase=True)
    paint_cmd = uuid.UUID(paint["stamp"]["commandId"]["value"])
    sql(f"INSERT INTO ledger_entries(save_id,command_id,reason,cash_change,earned,balance) VALUES ('{save}','{paint_cmd}','replay',0,0,0)")
    before = player.studio()
    player.send("StudioService/fitlivery", paint, 500)
    assert player.studio() == before
    assert sql(f"SELECT count(*) FROM garage_liveries WHERE save_id='{save}'").strip() == "0"
    print("PASS  failed livery ledger rolled back ownership, cash and revision")


def test_liveries():
    route = "StudioService/fitlivery"
    player, stranger = Player(), Player()
    fields = dict(vehicle="car", livery="sakura", purchase=True)
    order = player.change(**fields)
    post(route, "", order, 401)
    post(route, stranger.token, order, 404)
    for bad in (dict(vehicle="heli"), dict(livery="invalid"), dict(purchase="yes")):
        post(route, player.token, dict(order, **bad), 400)
    assert post(route, player.token, order, 400)["code"] == "nofunds"
    assert not player.studio()["garage"]
    player.complete("stars-sunny")
    order = player.change(**fields, price=box(0))
    assert post(route, player.token, dict(order, purchase=False), 400)["code"] == "notowned"
    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        first, replay = pool.map(lambda _: post(route, player.token, order), range(2))
    assert first == replay and first["update"]["entry"]["change"] == box(-180)
    player.revision += 1
    assert post(route, player.token, dict(order, livery="stock"), 409)["code"] == "commandreused"
    assert post(route, player.token, player.change(**dict(fields, vehicle="heavy")), 400)["code"] == "nofunds"
    player.send(route, player.change(vehicle="car", livery="stock", purchase=False))
    assert post(route, player.token, order) == first
    assert next(row for row in player.studio()["garage"] if row["fitted"])["livery"] == "stock"
    player.send(route, player.change(vehicle="car", livery="sakura", purchase=False))
    player.send(route, player.change(**fields))
    studio = player.studio()
    assert studio["studio"]["cash"] == box(0)
    assert [row["livery"] for row in studio["garage"] if row["fitted"]] == ["sakura"]
    assert len([e for e in studio["recent"] if e["reason"] == "livery"]) == 1
    second = post("PlayerService/openslot", player.token, {"slot": box(2)})
    assert not post("StudioService/getstudio", player.token, {"saveId": second["saveId"]})["garage"]
    print("PASS  livery ownership per save and vehicle, atomic duplicate requests, refitting and stock restoration")


def test_campaign():
    player = Player()
    for i in range(25):
        key = f"m{i:02}"
        player.complete(key, way="diverted" if i == 5 else ("loud" if i == 10 else "quiet"))
        access = player.board()["access"]
        assert ("kei" in access["party"]) == (not 15 <= i < 20)
        if i == 2:
            player.start({"Standard":{"mission":"faust"}}, 400)
        if i == 3:
            assert player.complete("faust")["result"]["reward"]["cash"] == box(180)
            assert player.complete("faust")["result"]["reward"]["cash"] == box(35)
        if i == 5:
            assert len(access["districts"]) == 4
    player.start({"Premiere": {"ending": "award"}}, 400)
    player.start({"Premiere": {"ending": "together"}}, 400)
    player.complete("m25")
    assert player.board()["access"]["postgame"]
    for track in ["story", "story", "test", "code", "art", "art"]:
        player.send("StudioService/investdevelopment", player.change(track=track))
    player.complete("m25", ending="award")
    for n in range(1, 6):
        player.complete(f"b{n:02}")
        player.send("MissionService/collecttape", player.change(tape=box(n)))
    player.send("MissionService/collecttape", player.change(tape=box(1)), 400)
    player.start({"Standard": {"mission": "secret"}}, 400)
    player.complete("m25", ending="together")
    for n in range(6, 11):
        player.send("MissionService/collecttape", player.change(tape=box(n)))
    for row in player.board()["entries"]:
        if row["key"] not in player.board()["history"]["cleared"]:
            player.complete(row["key"])
    board = player.board()
    assert sorted(board["history"]["endings"]) == ["award", "chaos", "together"]
    assert len(board["history"]["cleared"]) == len(board["entries"]) == 53
    career = post("CareerService/getcareer",player.token)
    assert all(p["current"]==p["target"] for p in career["overall"]["progress"].values())
    assert len(career["overall"]["recent"])==7
    assert career["overall"]["economy"]["balance"]==player.studio()["studio"]["cash"]
    assert all(career["overall"]["runs"][key]==1 for key in ("quiet","loud","diverted"))
    print("PASS  53 activities, three route outcomes, ten tapes, five bonds, three endings and free roam")


def test_accounts():
    service = "PlayerService/"
    guest = Player()
    guest.complete("m00")
    original = guest.token
    source = guest.save
    payload = dict(username="p_" + uuid.uuid4().hex[:18], password=uuid.uuid4().hex, role="admin")
    post(service+"registeraccount", original, dict(payload, username="ZzzAurak"), 409)
    post(service+"registeraccount", original, dict(payload, password="tiny"), 400)
    session = post(service+"registeraccount", original, payload)
    assert session["profile"]["role"] == "player" and session["slots"][0]["saveId"] == source
    guest.token = session["token"]["value"]
    assert guest.board()["history"]["cleared"] == ["m00"]
    post(service+"listslots", original, {}, 401)
    post(service+"setassists", guest.token, dict(invulnerable=True, oneShot=True, role="admin"), 403)
    post(service+"initializeadmin", guest.token, {}, 404)
    second = Player()
    post(service+"registeraccount", second.token, payload, 409)
    second.complete("stars-sunny")
    run = second.start({"Standard": {"mission": "m00"}})["run"]
    login = dict(payload, importGuest=True)
    post(service+"login", second.token, dict(login, password=uuid.uuid4().hex), 401)
    assert second.board()["active"] == run
    linked = post(service+"login", second.token, login)
    assert [s["saveId"] for s in linked["slots"]] == [source, second.save]
    post(service+"listslots", guest.token, {}, 401)
    post(service+"listslots", second.token, {}, 401)
    second.token = linked["token"]["value"]
    assert second.board()["active"] == run and second.studio()["studio"]["cash"] == box(180)
    post(service+"openslot", second.token, {"slot":box(3)})
    third = Player()
    third.complete("m00")
    assert post(service+"login", third.token, login, 409)["code"] == "slotsfull"
    assert third.board()["history"]["cleared"] == ["m00"] and second.board()["active"] == run
    separate = post(service+"login", third.token, dict(login, importGuest=False))
    assert len(separate["slots"]) == 3
    post(service+"logout", separate["token"]["value"])
    post(service+"getaccount", separate["token"]["value"], {}, 401)
    assert third.board()["history"]["cleared"] == ["m00"]
    print("PASS  account binding, guest transfer, session rotation, full-slot rollback, separate login, logout and role denial")


def test_password_change():
    service = "PlayerService/"
    change = service+"changepassword"
    user, other = Player(), Player()
    old, new = uuid.uuid4().hex, "更新 " + uuid.uuid4().hex
    fields = dict(currentPassword=old, newPassword=new)
    post(change, "", fields, 401)
    post(change, user.token, fields, 403)
    name = "pw_" + uuid.uuid4().hex[:16]
    before = user.complete("m00")
    user.token = post(service+"registeraccount", user.token, dict(username=name, password=old))["token"]["value"]
    current = user.token
    snapshot = user.board(), user.studio()
    for bad in [dict(currentPassword=new), dict(newPassword=old), dict(newPassword="short"),
                dict(newPassword=" " * 10), dict(newPassword="y" * 129)]:
        post(change, current, dict(fields, **bad), 400)
    assert (user.board(), user.studio()) == snapshot
    def attempt(_):
        try:
            return post(change, current, dict(fields, playerId=box(str(uuid.uuid4())), role="admin"))
        except AssertionError as error:
            assert error.args[0][1] == 401 and error.args[0][3]["code"] == "authrequired"
            return None

    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        attempts = list(pool.map(attempt, range(2)))
    assert attempts.count(None) == 1
    response = next(entry for entry in attempts if entry)
    assert all(text not in json.dumps(response, ensure_ascii=False) for text in (old, new, "digest", "salt"))
    user.token = response["token"]["value"]
    assert response["profile"]["role"] == "player" and user.token != current
    assert response["slots"][0]["revision"] == before["revision"]
    post(service+"getaccount", current, {}, 401)
    post(change, current, fields, 401)
    login = dict(username=name, importGuest=False)
    post(service+"login", other.token, dict(login, password=old), 401)
    assert (user.board(), user.studio()) == snapshot
    post(service+"logout", user.token)
    user.token = post(service+"login", other.token, dict(login, password=new))["token"]["value"]
    assert (user.board(), user.studio()) == snapshot
    post(service+"logout", user.token)
    print("PASS  guest denial, password checks, concurrent session rotation, old password rejected and saves preserved")


def test_career():
    view, edit = "CareerService/getcareer", "CareerService/savecareercard"
    player, stranger = Player(), Player()
    auth = dict(username="c_" + uuid.uuid4().hex[:12], password=uuid.uuid4().hex)
    card = dict(hero="midori", badge="debut")
    post(view, "", {}, 401)
    post(edit, player.token, dict(card=card), 403)
    post("MissionService/readactivitycatalog", player.token, {}, 404)
    result = post(view, player.token)
    assert result["overall"]["progress"]["activities"] == {"current":0, "target":53}
    assert result["overall"]["progress"]["mainStory"]["target"] == 26
    assert not any(row["unlocked"] for row in result["achievements"])
    player.token = post("PlayerService/registeraccount", player.token, auth)["token"]["value"]
    post(edit, player.token, dict(card=card, unlocked=True), 403)
    post(edit, player.token, dict(card=dict(hero="other")), 400)
    post(edit, player.token, dict(card=dict(hero="kei", badge="unknown")), 400)
    player.complete("m00")
    player.complete("m00")
    player.send("MissionService/collecttape", player.change(tape=box(1)))
    order = player.change(vehicle="car",livery="sakura",purchase=True)
    paint = player.send("StudioService/fitlivery", order)
    assert post("StudioService/fitlivery", player.token, order) == paint
    player.send("StudioService/investdevelopment", player.change(track="story"))
    player.send("StudioService/decorate", player.change(slot="a",item=box(1)))
    run = player.start({"Standard":{"mission":"m01"}})["run"]
    player.send("MissionService/abandonrun",player.change(runId=run["id"]))
    player.start({"Standard":{"mission":"m01"}})
    snapshot = player.board(), player.studio()
    assert post(edit, player.token, dict(card=card)) == card
    assert post(edit, player.token, dict(card=card)) == card
    assert post(edit, player.token, dict(card=dict(hero="arisu", badge="legend")), 403)["code"]=="locked"
    first = post(view, player.token)
    assert first["card"] == card and (player.board(),player.studio()) == snapshot
    assert first["overall"]["runs"] == dict(settled=2, firstClears=1, replays=1, active=1,
        abandoned=1, quiet=0, loud=0, diverted=0)
    assert first["overall"]["economy"]["income"] == box(370)
    assert first["overall"]["economy"]["spent"] == box(360)
    assert first["overall"]["economy"]["balance"] == snapshot[1]["studio"]["cash"] == box(10)
    assert first["overall"]["recent"][0]["outcome"] == {"Active":{}}
    assert first["overall"]["recent"][1]["outcome"] == {"Abandoned":{}}
    assert first["overall"]["recent"][2]["outcome"]["Settled"]["result"]["first"] is False
    foreign = post(view, stranger.token, dict(saveId=player.save,playerId=box(str(uuid.uuid4()))))
    assert foreign["overall"]["recent"]==[] and foreign["card"]["badge"] is None
    stranger.complete("m00")
    stranger.send("MissionService/collecttape",stranger.change(tape=box(1)))
    linked = post("PlayerService/login",stranger.token,dict(auth,importGuest=True))
    token = linked["token"]["value"]
    combined = post(view,token)
    assert combined["slots"][0]["stats"]==first["overall"] and combined["card"]==card
    assert combined["slots"][1]["stats"]["recent"][0]["slot"]==box(2)
    total = combined["overall"]
    assert total["progress"]["activities"]["current"]==1 and total["progress"]["tapes"]["current"]==1
    assert total["runs"]["firstClears"]==2 and total["runs"]["settled"]==3 and total["runs"]["replays"]==1
    assert total["economy"]["balance"] == box(345)
    assert total["recent"][0]["slot"] == box(2)
    assert post(edit,token,dict(card=dict(hero="arisu",badge=None)))==dict(hero="arisu",badge=None)
    post("PlayerService/logout",token)
    print("PASS  career isolation, cross-slot coverage, ledger, recent runs, earned titles and persistent card")


def test_admin():
    from pathlib import Path
    service = "PlayerService/"
    guest = Player()
    key = Path(os.environ["KIVOTOS_TEST_ADMIN_FILE"])
    assert key.name == "test-zzzaurak.txt"
    login = dict(username="zzzaurak", password=key.read_text().strip(), importGuest=False)
    session = post(service+"login", guest.token, login)
    assert session["profile"]["role"] == "admin"
    guest.token = session["token"]["value"]
    opened = post(service+"openslot", guest.token, {"slot": box(1)})
    guest.save, guest.revision = opened["saveId"], opened["revision"]["value"]
    profile = post(service+"setassists", guest.token, dict(invulnerable=True, oneShot=True))
    assert profile["invulnerable"] and profile["oneShot"] and profile == post(service+"getaccount", guest.token)
    board = guest.board()
    assert all("Available" in row["choice"] for row in board["entries"])
    assert len(board["history"]["tapes"]) == 10 and len(board["history"]["endings"]) == 3
    assert len(board["access"]["party"]) == 5 and len(board["access"]["districts"]) == 6
    assert board["access"]["postgame"] and all(not option["missing"] for option in board["premiere"])
    studio = guest.studio()
    assert len(studio["garage"]) == 30 and all(level == box(3) for level in studio["studio"]["development"].values())
    assert len(studio["studio"]["interior"]["owned"]) == len(json.loads((db.ROOT/"content/decor.json").read_text()))
    guest.send("StudioService/fitlivery", guest.change(vehicle="heavy",livery="midnight",purchase=False))
    guest.send("StudioService/decorate", guest.change(slot="a",item=box(1)))
    assert guest.studio()["studio"]["cash"] == studio["studio"]["cash"]
    actual = post("CareerService/getcareer", guest.token)
    # A previous test run may have left real history on this persistent test account.
    save = uuid.UUID(guest.save["value"])
    progress = next(row["stats"]["progress"] for row in actual["slots"] if row["slot"]==box(1))
    assert progress["tapes"]["current"] == int(sql(f"SELECT count(*) FROM tapes WHERE save_id='{save}'"))
    assert progress["endings"]["current"] == int(sql(f"SELECT count(DISTINCT ending) FROM mission_runs WHERE save_id='{save}'"))
    assert progress["activities"]["current"] == int(sql(f"SELECT count(*) FROM first_clears WHERE save_id='{save}'"))
    guest.complete("m24")
    guest.complete("m25", ending="together")
    post(service+"setassists", guest.token, dict(invulnerable=False, oneShot=False))
    post(service+"logout", guest.token)
    print("PASS  administrator grant, world/party/endings, free garage and decor, full development and switches")


if __name__ == "__main__":
    test_accounts()
    test_password_change()
    test_career()
    test_admin()
    test_retries()
    test_rollback()
    test_liveries()
    test_campaign()
