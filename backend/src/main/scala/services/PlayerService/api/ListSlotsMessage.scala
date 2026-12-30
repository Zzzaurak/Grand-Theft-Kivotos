package services.PlayerService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.NoRequestMessage
import services.PlayerService.objects.{GameSave, PlayerId}
import services.PlayerService.tables.GameSaveTable.GameSaveTable

/** List the signed-in guest's existing save slots in display order. */
final case class ListSlotsMessage(playerId: PlayerId) extends NoRequestMessage[List[GameSave]]:
  override def plan(connection: Connection): IO[List[GameSave]] =
    GameSaveTable.list(connection, playerId)

object ListSlotsMessage:
  given Encoder[ListSlotsMessage] = deriveEncoder
  given Decoder[ListSlotsMessage] = deriveDecoder
