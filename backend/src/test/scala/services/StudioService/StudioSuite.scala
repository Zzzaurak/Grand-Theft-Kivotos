package services.StudioService

import scala.compiletime.testing.typeCheckErrors
import io.circe.parser.decode
import io.circe.syntax.*
import services.StudioService.objects.*
import services.StudioService.utils.StudioRules
import services.system.objects.ErrorCode

final class StudioSuite extends munit.FunSuite:
  test("livery offers cover every style, round-trip and charge the quoted price only on confirmation") {
    val initial = StudioRules.initial.copy(cash = Cash(3200))
    assertEquals(StudioRules.liveries.map(_.livery), Livery.values.toList)
    StudioRules.liveries.foreach { offer =>
      assertEquals(decode[LiveryOffer](offer.asJson.noSpaces), Right(offer))
      val quote = StudioRules.fit(initial, Nil, GarageModel.Car, offer.livery, purchase = true)
      val update = quote.fold(error => fail(error.detail), identity)
      assertEquals(update.studio.cash, Cash(3200 - offer.price.value))
      assertEquals(update.entry.reason, LedgerReason.Livery)
      assertEquals(update.entry.change.value, -offer.price.value)
      if offer.livery != Livery.Stock then
        assert(StudioRules.fit(initial, Nil, GarageModel.Car, offer.livery, false).left.exists(_.code == ErrorCode.NotOwned))
    }
    assert(decode[Livery]("\"forged\"").isLeft)
    assert(decode[GarageModel]("\"heli\"").isLeft)
  }

  test("stock and owned liveries are free at zero balance, ownership is specific to the chassis") {
    val owned = List(GarageFinish(GarageModel.Light, Livery.Midnight, fitted = false))
    def cost(vehicle: GarageModel, style: Livery, buy: Boolean) =
      StudioRules.fit(StudioRules.initial, owned, vehicle, style, buy).map(_.entry.change)
    assertEquals(cost(GarageModel.Light, Livery.Midnight, false), Right(CashChange(0)))
    assertEquals(cost(GarageModel.Light, Livery.Midnight, true), Right(CashChange(0)))
    assertEquals(cost(GarageModel.Bike, Livery.Stock, false), Right(CashChange(0)))
    assert(cost(GarageModel.Heavy, Livery.Midnight, true).left.exists(_.code == ErrorCode.NoFunds))
  }

  test("research purchases conserve cash and stop at level three") {
    val studio = StudioRules.initial.copy(cash = Cash(1000))
    val upgraded = (1 to 3).foldLeft(studio) { (before, _) =>
      val quote = StudioRules.quote(before.development, ResearchTrack.Code)
      val result = StudioRules.invest(before, ResearchTrack.Code).fold(error => fail(error.detail), identity)
      assertEquals(quote.price, Some(Cash(-result.entry.change.value)))
      result.studio
    }
    assertEquals(upgraded.cash, Cash(120))
    assertEquals(upgraded.development.code, ResearchLevel(3))
    assert(StudioRules.invest(upgraded, ResearchTrack.Code).isLeft)
    assert(StudioRules.invest(StudioRules.initial, ResearchTrack.Art).isLeft)
  }

  test("an unrelated service cannot mint an outcome through its constructor") {
    assert(typeCheckErrors("""
      import services.MissionService.objects.*
      new VerifiedOutcome(ActivityKey.Premiere, OutcomeRoute.Standard, Some(Ending.Award), Set.empty)
    """).nonEmpty)
  }

  test("grant arithmetic rejects overflow and negative credits") {
    val studio = StudioRules.initial.copy(cash = Cash(Long.MaxValue))
    assert(StudioRules.credit(studio, Grant(Cash(1), Clout(0)), LedgerReason.Tape).isLeft)
    assert(StudioRules.credit(studio, Grant(Cash(-1), Clout(1)), LedgerReason.Replay).isLeft)
  }
