package services.PlayerService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.APIMessage
import services.PlayerService.objects.*
import services.PlayerService.tables.GameSaveTable.GameSaveTable
import services.PlayerService.tables.CommandReceiptTable.CommandReceiptTable
import services.system.objects.{ApiError, ErrorCode}

/** Close an accepted change within its caller's transaction. Keep the exact typed reply for retries. */
final case class ConfirmChangeMessage(stamp: ChangeStamp, command: SavedCommand) extends APIMessage[SaveRevision]:
  override def plan(connection: Connection): IO[SaveRevision] =
    for
      advanced <- GameSaveTable.advance(connection, stamp.saveId, stamp.baseRevision)
      _ <- IO.raiseUnless(advanced)(ApiError(ErrorCode.StaleSave, "提交时存档发生变化，请同步后重试。", 409))
      _ <- CommandReceiptTable.record(connection, stamp.saveId, stamp.commandId, command)
    yield SaveRevision(stamp.baseRevision.value + 1)

object ConfirmChangeMessage:
  given Encoder[ConfirmChangeMessage] = deriveEncoder
  given Decoder[ConfirmChangeMessage] = deriveDecoder
