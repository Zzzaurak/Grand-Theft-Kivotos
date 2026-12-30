package services.PlayerService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.PlayerService.objects.*
import services.PlayerService.tables.AccountTable.AccountTable
import services.system.api.APIMessage
import services.PlayerService.objects.apiTypes.AccountProfile
import services.system.objects.{ApiError, ErrorCode}

/** Set both combat switches only on an administrator row, returning its stored settings. */
final case class SetAssistsMessage(playerId: PlayerId, invulnerable: Boolean, oneShot: Boolean) extends APIMessage[AccountProfile]:
  override def plan(connection: Connection): IO[AccountProfile] =
    AccountTable.setAssists(connection, playerId, invulnerable, oneShot).flatMap(row =>
      IO.fromOption(row)(ApiError(ErrorCode.Forbidden, "仅管理员可以调整战斗辅助。", 403)))

object SetAssistsMessage:
  given Encoder[SetAssistsMessage] = deriveEncoder
  given Decoder[SetAssistsMessage] = deriveDecoder
