package services.PlayerService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.APIMessage
import services.PlayerService.objects.{PlayerId, SessionToken}
import services.PlayerService.tables.PlayerSessionTable.PlayerSessionTable
import services.system.objects.{ApiError, ErrorCode}

/** Only the HTTP router resolves external tokens to trusted player IDs. */
final case class ResolveSessionMessage(token: SessionToken) extends APIMessage[PlayerId]:
  override def plan(connection: Connection): IO[PlayerId] =
    PlayerSessionTable.resolve(connection, token).flatMap(found =>
      IO.fromOption(found)(ApiError(ErrorCode.AuthRequired, "找不到这张玩家证，请重新进入标题画面。", 401))
    )

object ResolveSessionMessage:
  given Encoder[ResolveSessionMessage] = deriveEncoder
  given Decoder[ResolveSessionMessage] = deriveDecoder
