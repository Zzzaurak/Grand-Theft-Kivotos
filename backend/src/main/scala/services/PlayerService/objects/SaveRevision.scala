package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class SaveRevision(value: Long)

object SaveRevision:
  given Encoder[SaveRevision] = deriveEncoder
  given Decoder[SaveRevision] = deriveDecoder
