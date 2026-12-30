package services.PlayerService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.PlayerService.objects.*
import services.PlayerService.tables.AccountTable.AccountTable
import services.system.api.NoRequestMessage
import services.PlayerService.objects.apiTypes.AccountProfile

/** Resolve capabilities from the authenticated player. Never serialize password material. */
final case class GetAccountMessage(playerId: PlayerId) extends NoRequestMessage[AccountProfile]:
  override def plan(connection: Connection): IO[AccountProfile] =
    AccountTable.find(connection, playerId).map(_.getOrElse(AccountProfile(None, AccountRole.Guest, false, false)))

object GetAccountMessage:
  given Encoder[GetAccountMessage] = deriveEncoder
  given Decoder[GetAccountMessage] = deriveDecoder
