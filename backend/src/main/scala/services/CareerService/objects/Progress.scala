package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Progress(current: Long, target: Long)

object Progress:
  given Encoder[Progress] = deriveEncoder
  given Decoder[Progress] = deriveDecoder
