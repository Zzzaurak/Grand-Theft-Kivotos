package services.PlayerService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.PlayerService.objects.*
import services.PlayerService.tables.AccountTable.AccountTable
import services.system.api.NoRequestMessage
import services.PlayerService.tables.PlayerSessionTable.PlayerSessionTable
import services.system.objects.{ApiError, ErrorCode}

/** Revoke the current account session. A separate local guest can be resumed without credentials. */
final case class LogoutMessage(playerId: PlayerId) extends NoRequestMessage[Boolean]:
  override def plan(connection: Connection): IO[Boolean] =
    for
      account <- AccountTable.find(connection, playerId)
      _ <- IO.raiseWhen(account.isEmpty)(ApiError(ErrorCode.InvalidState, "当前为游客。", 409))
      _ <- PlayerSessionTable.revoke(connection, playerId)
    yield true

object LogoutMessage:
  given Encoder[LogoutMessage] = deriveEncoder
  given Decoder[LogoutMessage] = deriveDecoder
