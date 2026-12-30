package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Clout(value: Long)

object Clout:
  given Encoder[Clout] = deriveEncoder
  given Decoder[Clout] = deriveDecoder
