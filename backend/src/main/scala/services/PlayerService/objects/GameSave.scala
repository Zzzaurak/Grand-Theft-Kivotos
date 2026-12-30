package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class GameSave(saveId: SaveId, slot: SlotNumber, revision: SaveRevision)

object GameSave:
  given Encoder[GameSave] = deriveEncoder
  given Decoder[GameSave] = deriveDecoder
