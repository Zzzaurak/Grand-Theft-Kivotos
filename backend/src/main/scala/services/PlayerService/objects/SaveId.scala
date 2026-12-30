package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.util.UUID

final case class SaveId(value: UUID)

object SaveId:
  given Encoder[SaveId] = deriveEncoder
  given Decoder[SaveId] = deriveDecoder
