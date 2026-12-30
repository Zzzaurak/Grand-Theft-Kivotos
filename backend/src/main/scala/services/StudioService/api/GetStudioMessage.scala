package services.StudioService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import services.PlayerService.api.GetAccountMessage
import services.PlayerService.objects.AccountRole
import java.sql.Connection
import services.system.api.APIMessage
import services.PlayerService.api.RequireSaveMessage
import services.PlayerService.objects.{PlayerId, SaveId}
import services.StudioService.objects.*
import services.StudioService.objects.apiTypes.StudioResponse
import services.StudioService.tables.LedgerEntryTable.LedgerEntryTable
import services.StudioService.tables.LiveryTable.LiveryTable
import services.StudioService.utils.StudioRules
import services.system.database.Resources

/** Read workshop, research, furniture, garage and recent entries under the same save lock. */
final case class GetStudioMessage(playerId: PlayerId, saveId: SaveId) extends APIMessage[StudioResponse]:
  override def plan(connection: Connection): IO[StudioResponse] =
    for
      save <- RequireSaveMessage(playerId, saveId).plan(connection)
      account <- GetAccountMessage(playerId).plan(connection)
      admin = account.role == AccountRole.Admin
      studio <- ReadProgressMessage(saveId, admin).plan(connection)
      offers = ResearchTrack.values.toList.map(track => StudioRules.quote(studio.development, track))
      store <- Resources.read[List[DecorOffer]]("decor.json")
      ledger <- LedgerEntryTable.recent(connection, saveId)
      garage <- LiveryTable.list(connection, saveId).map(StudioRules.garage(_, admin))
    yield StudioResponse(save.revision, studio, offers, store, ledger, StudioRules.liveries, garage)

object GetStudioMessage:
  given Encoder[GetStudioMessage] = deriveEncoder
  given Decoder[GetStudioMessage] = deriveDecoder
