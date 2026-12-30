package services.PlayerService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.APIMessage
import java.util.UUID
import services.PlayerService.objects.*
import services.PlayerService.tables.GameSaveTable.GameSaveTable
import services.system.objects.{ApiError, ErrorCode}

/** Open a slot or create it once. Concurrent opens cannot reset an existing campaign. */
final case class OpenSlotMessage(playerId: PlayerId, slot: SlotNumber) extends APIMessage[GameSave]:
  override def plan(connection: Connection): IO[GameSave] =
    for
      _ <- IO.raiseUnless((1 to 3).contains(slot.value))(ApiError(ErrorCode.BadInput, "请选择一至三号存档。"))
      id <- IO.blocking(SaveId(UUID.randomUUID()))
      save <- GameSaveTable.open(connection, playerId, slot, id)
    yield save

object OpenSlotMessage:
  given Encoder[OpenSlotMessage] = deriveEncoder
  given Decoder[OpenSlotMessage] = deriveDecoder
