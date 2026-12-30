package services.PlayerService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.APIMessage
import services.PlayerService.objects.*
import services.PlayerService.tables.GameSaveTable.GameSaveTable
import services.system.objects.{ApiError, ErrorCode}

/** Acquire the save row lock before any subordinate read or write, also verifying ownership. */
final case class RequireSaveMessage(playerId: PlayerId, saveId: SaveId) extends APIMessage[GameSave]:
  override def plan(connection: Connection): IO[GameSave] =
    GameSaveTable.lockOwned(connection, playerId, saveId).flatMap(found =>
      IO.fromOption(found)(ApiError(ErrorCode.NotFound, "找不到这个存档。", 404))
    )

object RequireSaveMessage:
  given Encoder[RequireSaveMessage] = deriveEncoder
  given Decoder[RequireSaveMessage] = deriveDecoder
