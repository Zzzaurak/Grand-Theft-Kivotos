package services.MissionService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import services.PlayerService.api.GetAccountMessage
import services.PlayerService.objects.AccountRole
import java.sql.Connection
import services.system.api.APIMessage
import services.MissionService.objects.*
import services.MissionService.tables.MissionRunTable.MissionRunTable
import services.MissionService.utils.{Campaign, HistoryReader}
import services.StudioService.api.ReadProgressMessage
import services.system.database.Resources
import services.MissionService.objects.apiTypes.BoardResponse
import services.PlayerService.api.RequireSaveMessage
import services.PlayerService.objects.{PlayerId, SaveId}

/** Compute offers, locked reasons, endings and a resumable run from consistent save history. */
final case class GetBoardMessage(playerId: PlayerId, saveId: SaveId) extends APIMessage[BoardResponse]:
  override def plan(connection: Connection): IO[BoardResponse] =
    for
      save <- RequireSaveMessage(playerId, saveId).plan(connection)
      book <- Resources.read[RuleBook]("contract.json")
      account <- GetAccountMessage(playerId).plan(connection)
      admin = account.role == AccountRole.Admin
      saved <- HistoryReader.read(connection, saveId)
      history = if admin then saved.copy(tapes = book.tapes.map(_.id).toSet, endings = Ending.values.toSet) else saved
      studio <- ReadProgressMessage(saveId, admin).plan(connection)
      active <- MissionRunTable.active(connection, saveId)
    yield BoardResponse(save.revision, book.version, history, Campaign.access(history, admin),
      Campaign.board(book, history, studio, admin), Campaign.premiere(history, studio.development, admin), active)

object GetBoardMessage:
  given Encoder[GetBoardMessage] = deriveEncoder
  given Decoder[GetBoardMessage] = deriveDecoder
