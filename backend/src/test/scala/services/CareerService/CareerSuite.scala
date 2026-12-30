package services.CareerService

import io.circe.parser.decode
import io.circe.syntax.*
import munit.FunSuite
import services.CareerService.objects.*
import services.CareerService.objects.apiTypes.CareerResponse
import services.CareerService.utils.CareerRules
import services.MissionService.objects.*
import services.MissionService.objects.apiTypes.ActivityCatalog
import services.PlayerService.objects.SlotNumber
import services.StudioService.objects.*
import services.system.objects.ErrorCode

final class CareerSuite extends FunSuite:
  private val first = ActivityKey.Episode(EpisodeId.M00)
  private val bank = ActivityKey.Episode(EpisodeId.Faust)
  private val truck = ActivityKey.Heist(HeistId.M05)
  private val liner = ActivityKey.Heist(HeistId.M10)
  private val book = ActivityCatalog(Set(first, bank, truck, liner), Set(first, truck, liner), Set(TapeId(1), TapeId(2)))
  private val card = CareerCard(Hero.Yuzu, None)
  private val empty = SlotRecords(SlotNumber(1), History(Set.empty, Set.empty, Set.empty), Nil, Nil, Nil)

  private def totals(rows: SlotRecords*): CareerResponse =
    CareerRules.report(book, rows.toList, card).fold(error => fail(error.detail), identity)

  private def award(summary: CareerResponse, id: Badge): Achievement =
    summary.achievements.find(_.badge == id).getOrElse(fail("missing achievement"))

  test("empty careers have catalog targets without slots, synthetic clears or earnings") {
    val summary = totals()
    assertEquals(summary.slots, Nil)
    assertEquals(summary.overall.progress.activities, Progress(0, 4))
    assertEquals(summary.overall.economy.balance, Cash(0))
    assertEquals(summary.overall.economy.breakdown.map(_.reason), LedgerReason.values.toList)
    assert(summary.achievements.forall(a => !a.unlocked))
    assertEquals(decode[CareerResponse](summary.asJson.noSpaces), Right(summary))
  }

  test("coverage is a union, rewards and runs accumulate per slot, unfinished runs are separate") {
    val one = empty.copy(
      history = History(Set(first), Set(TapeId(1)), Set.empty),
      tallies = List(RunTally(first, RunStatus.Settled, Some(OutcomeRoute.Standard), 3),
        RunTally(truck, RunStatus.Active, None, 1)),
      ledger = List(LedgerTotal(LedgerReason.FirstClear, CashChange(260), Clout(60)),
        LedgerTotal(LedgerReason.Replay, CashChange(70), Clout(24)),
        LedgerTotal(LedgerReason.Research, CashChange(-120), Clout(0))))
    val two = one.copy(slot = SlotNumber(2), history = History(Set(first, bank), Set(TapeId(1)), Set.empty),
      tallies = List(RunTally(first, RunStatus.Settled, Some(OutcomeRoute.Standard), 1),
        RunTally(bank, RunStatus.Settled, Some(OutcomeRoute.Standard), 1),
        RunTally(liner, RunStatus.Abandoned, None, 2)),
      ledger = List(LedgerTotal(LedgerReason.FirstClear, CashChange(440), Clout(120))))
    val view = totals(one, two)
    assertEquals(view.overall.progress.activities, Progress(2, 4))
    assertEquals(view.overall.progress.mainStory, Progress(1, 3))
    assertEquals(view.overall.progress.tapes, Progress(1, 2))
    assertEquals(view.overall.runs, RunTotals(5, 3, 2, 2, 1, 0, 0, 0))
    assertEquals(view.overall.economy.income, Cash(770))
    assertEquals(view.overall.economy.balance, Cash(650))
    assertEquals(view.overall.economy.clout, Clout(204))
    assertEquals(view.slots.map(_.stats.economy.balance), List(Cash(210), Cash(440)))
    assert(award(view, Badge.Faust).unlocked)
    assert(!award(view, Badge.Collector).unlocked)
  }

  test("the three heist outcomes must belong to the same heist and reruns cannot inflate progress") {
    val slot = empty.copy(history = History(Set(truck, liner), Set.empty, Set.empty), tallies = List(
      RunTally(truck, RunStatus.Settled, Some(OutcomeRoute.Quiet), 8),
      RunTally(truck, RunStatus.Settled, Some(OutcomeRoute.Diverted), 1),
      RunTally(liner, RunStatus.Settled, Some(OutcomeRoute.Loud), 1)))
    val locked = totals(slot)
    val chosen = CareerCard(Hero.Kei, Some(Badge.Strategist))
    assertEquals(award(locked, Badge.Strategist).progress, Progress(2, 3))
    assertEquals(CareerRules.authorize(chosen, locked.achievements).left.map(_.code), Left(ErrorCode.Locked))
    val won = totals(slot.copy(tallies = RunTally(truck, RunStatus.Settled, Some(OutcomeRoute.Loud), 1) :: slot.tallies))
    assertEquals(CareerRules.authorize(chosen, won.achievements), Right(chosen))
    assertEquals(CareerRules.authorize(card, Nil), Right(card))
    assert(decode[CareerCard]("""{"hero":"missing","badge":"debut"}""").isLeft)
  }

  test("recent runs merge newest-first between slots with a bounded window") {
    def row(slot: Int, start: Long): RecentRun =
      RecentRun(SlotNumber(slot), first, start, RunResult.Abandoned)
    val a = empty.copy(recent = (0L to 12L by 2L).toList.map(row(1, _)))
    val b = empty.copy(slot = SlotNumber(2), recent = (1L to 13L by 2L).toList.map(row(2, _)))
    val view = totals(a, b)
    assertEquals(view.overall.recent.map(_.startedAtMs), (13L to 7L by -1L).toList)
    assertEquals(decode[CareerResponse](view.asJson.noSpaces), Right(view))
  }

  test("cross-slot aggregation rejects overflow instead of wrapping the account balance") {
    val big = empty.copy(ledger = List(LedgerTotal(LedgerReason.FirstClear, CashChange(Long.MaxValue), Clout(0))))
    val report = CareerRules.report(book, List(big, big.copy(slot = SlotNumber(2))), card)
    assertEquals(report.left.map(_.code), Left(ErrorCode.InvalidState))
  }
