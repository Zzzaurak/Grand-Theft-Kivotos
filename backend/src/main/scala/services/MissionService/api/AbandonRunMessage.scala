package services.MissionService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.APIMessage
import io.circe.Json
import io.circe.syntax.*
import services.PlayerService.api.{BeginChangeMessage, ConfirmChangeMessage}
import services.PlayerService.objects.{ChangeDecision, ChangeStamp, PlayerId, SavedCommand}
import services.MissionService.objects.*
import services.MissionService.tables.MissionRunTable.MissionRunTable
import services.MissionService.objects.apiTypes.AbandonRunResponse
import services.system.objects.{ApiError, ErrorCode}

/** Close only the named active run without rewards or changes to first-clear history. */
final case class AbandonRunMessage(playerId: PlayerId, stamp: ChangeStamp, runId: RunId) extends APIMessage[AbandonRunResponse]:
  override def plan(connection: Connection): IO[AbandonRunResponse] =
    val request = Json.obj(productPrefix -> this.asJson)
    BeginChangeMessage(playerId, stamp, request).plan(connection).flatMap {
      case ChangeDecision.Replay(reply) => IO.fromEither(reply.as[AbandonRunResponse])
      case ChangeDecision.Accepted(revision) =>
        for
          abandoned <- MissionRunTable.abandon(connection, stamp.saveId, runId)
          _ <- IO.raiseUnless(abandoned)(ApiError(ErrorCode.NotActive, "这局已经结束。", 409))
          response = AbandonRunResponse(revision, runId)
          _ <- ConfirmChangeMessage(stamp, SavedCommand(request, response.asJson)).plan(connection)
        yield response
    }

object AbandonRunMessage:
  given Encoder[AbandonRunMessage] = deriveEncoder
  given Decoder[AbandonRunMessage] = deriveDecoder
