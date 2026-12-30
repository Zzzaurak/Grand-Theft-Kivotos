package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class ChangeStamp(saveId: SaveId, baseRevision: SaveRevision, commandId: CommandId)

object ChangeStamp:
  given Encoder[ChangeStamp] = deriveEncoder
  given Decoder[ChangeStamp] = deriveDecoder
