package services.CareerService.api

import cats.effect.IO
import cats.syntax.all.*
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.CareerService.objects.{CareerCard, SlotRecords}
import services.CareerService.objects.apiTypes.CareerResponse
import services.CareerService.tables.CareerCardTable.CareerCardTable
import services.CareerService.utils.CareerRules
import services.MissionService.api.ReadActivityCatalogMessage
import services.MissionService.objects.{Hero, History}
import services.MissionService.tables.FirstClearTable.FirstClearTable
import services.MissionService.tables.MissionRunTable.MissionRunTable
import services.MissionService.tables.TapeTable.TapeTable
import services.PlayerService.api.GetAccountMessage
import services.PlayerService.objects.{AccountRole, PlayerId}
import services.PlayerService.tables.GameSaveTable.GameSaveTable
import services.StudioService.tables.LedgerEntryTable.LedgerEntryTable
import services.system.api.NoRequestMessage

/** Return this player's overall and per-slot data. Lock the player's slots in
  * order before reading their history, with bounded recent rows per slot.
  */
final case class GetCareerMessage(playerId: PlayerId) extends NoRequestMessage[CareerResponse]:
  override def plan(connection: Connection): IO[CareerResponse] =
    for
      catalog <- ReadActivityCatalogMessage().plan(connection)
      account <- GetAccountMessage(playerId).plan(connection)
      card <- CareerCardTable.find(connection, playerId)
      defaultHero = if account.role == AccountRole.Admin then Hero.Kei else Hero.Momoi
      slots <- GameSaveTable.lockAll(connection, playerId)
      records <- slots.traverse { slot =>
        for
          cleared <- FirstClearTable.list(connection, slot.saveId)
          tapes <- TapeTable.list(connection, slot.saveId)
          endings <- MissionRunTable.endings(connection, slot.saveId)
          counts <- MissionRunTable.tallies(connection, slot.saveId)
          ledger <- LedgerEntryTable.totals(connection, slot.saveId)
          recent <- MissionRunTable.recent(connection, slot, CareerRules.recentLimit)
        yield SlotRecords(slot.slot, History(cleared, tapes, endings), counts, ledger, recent)
      }
      result <- IO.fromEither(CareerRules.report(catalog, records, card.getOrElse(CareerCard(defaultHero, None))))
    yield result

object GetCareerMessage:
  given Encoder[GetCareerMessage] = deriveEncoder
  given Decoder[GetCareerMessage] = deriveDecoder
