package services.PlayerService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.NoRequestMessage
import java.util.UUID
import services.PlayerService.objects.{PlayerId, SessionToken}
import services.PlayerService.objects.apiTypes.CreateGuestResponse
import services.PlayerService.tables.PlayerTable.PlayerTable
import services.PlayerService.tables.PlayerSessionTable.PlayerSessionTable

/** Create a guest and its persistent local session atomically. Only the bearer token leaves the server. */
final case class CreateGuestMessage() extends NoRequestMessage[CreateGuestResponse]:
  override def plan(connection: Connection): IO[CreateGuestResponse] =
    for
      player <- IO.blocking(PlayerId(UUID.randomUUID()))
      token <- IO.blocking(SessionToken(UUID.randomUUID().toString + UUID.randomUUID().toString))
      _ <- PlayerTable.insert(connection, player)
      _ <- PlayerSessionTable.insert(connection, player, token)
    yield CreateGuestResponse(token)

object CreateGuestMessage:
  given Encoder[CreateGuestMessage] = deriveEncoder
  given Decoder[CreateGuestMessage] = deriveDecoder
