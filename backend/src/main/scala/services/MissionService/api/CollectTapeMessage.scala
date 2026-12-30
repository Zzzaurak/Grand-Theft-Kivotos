package services.MissionService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import services.PlayerService.api.GetAccountMessage
import services.PlayerService.objects.AccountRole
import java.sql.Connection
import services.system.api.APIMessage
import io.circe.Json
import io.circe.syntax.*
import services.PlayerService.api.{BeginChangeMessage, ConfirmChangeMessage}
import services.PlayerService.objects.{ChangeDecision, ChangeStamp, PlayerId, SavedCommand}
import services.MissionService.objects.*
import services.MissionService.tables.MissionRunTable.MissionRunTable
import services.MissionService.utils.{Campaign, HistoryReader}
import services.MissionService.tables.TapeTable.TapeTable
import services.MissionService.objects.apiTypes.CollectTapeResponse
import services.StudioService.api.ApplyRewardMessage
import services.StudioService.objects.{Cash, Clout, Grant, LedgerReason}
import services.system.database.Resources
import services.system.objects.{ApiError, ErrorCode}

/** Register a new collectible in an unlocked free-roam district, once per save. */
final case class CollectTapeMessage(playerId: PlayerId, stamp: ChangeStamp, tape: TapeId) extends APIMessage[CollectTapeResponse]:
  override def plan(connection: Connection): IO[CollectTapeResponse] =
    val request = Json.obj(productPrefix -> this.asJson)
    BeginChangeMessage(playerId, stamp, request).plan(connection).flatMap {
      case ChangeDecision.Replay(reply) => IO.fromEither(reply.as[CollectTapeResponse])
      case ChangeDecision.Accepted(revision) =>
        for
          active <- MissionRunTable.active(connection, stamp.saveId)
          _ <- IO.raiseWhen(active.nonEmpty)(ApiError(ErrorCode.AlreadyRunning, "有一局正在进行，请先继续或放弃。", 409))
          book <- Resources.read[RuleBook]("contract.json")
          account <- GetAccountMessage(playerId).plan(connection)
          admin = account.role == AccountRole.Admin
          saved <- HistoryReader.read(connection, stamp.saveId)
          history = if admin then saved.copy(tapes = book.tapes.map(_.id).toSet, endings = Ending.values.toSet) else saved
          found <- IO.fromEither(Campaign.discovery(book, history, tape))
          _ <- TapeTable.insert(connection, stamp.saveId, found.id)
          update <- ApplyRewardMessage(stamp, Grant(Cash(75), Clout(25)), LedgerReason.Tape, admin).plan(connection)
          response = CollectTapeResponse(revision, found.id, update, history.tapes.size + 1)
          _ <- ConfirmChangeMessage(stamp, SavedCommand(request, response.asJson)).plan(connection)
        yield response
    }

object CollectTapeMessage:
  given Encoder[CollectTapeMessage] = deriveEncoder
  given Decoder[CollectTapeMessage] = deriveDecoder
