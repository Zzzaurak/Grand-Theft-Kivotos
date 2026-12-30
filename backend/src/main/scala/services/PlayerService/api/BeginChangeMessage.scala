package services.PlayerService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.APIMessage
import io.circe.Json
import services.PlayerService.objects.*
import services.PlayerService.tables.CommandReceiptTable.CommandReceiptTable
import services.system.objects.{ApiError, ErrorCode}

/** Authenticate save ownership and check for a replay before checking the revision. */
final case class BeginChangeMessage(playerId: PlayerId, stamp: ChangeStamp, request: Json) extends APIMessage[ChangeDecision]:
  override def plan(connection: Connection): IO[ChangeDecision] =
    for
      save <- RequireSaveMessage(playerId, stamp.saveId).plan(connection)
      found <- CommandReceiptTable.find(connection, stamp.saveId, stamp.commandId)
      decision <- found match
        case Some(saved) if saved.request == request =>
          IO.pure(ChangeDecision.Replay(saved.reply))
        case Some(_) =>
          IO.raiseError(ApiError(ErrorCode.CommandReused, "同一个请求编号不能用于不同的操作。", 409))
        case None if save.revision != stamp.baseRevision =>
          IO.raiseError(ApiError(ErrorCode.StaleSave, "存档已更新，请同步后重试。", 409))
        case None =>
          IO.pure(ChangeDecision.Accepted(SaveRevision(save.revision.value + 1)))
    yield decision

object BeginChangeMessage:
  given Encoder[BeginChangeMessage] = deriveEncoder
  given Decoder[BeginChangeMessage] = deriveDecoder
