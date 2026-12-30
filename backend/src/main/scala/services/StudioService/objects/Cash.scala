package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Cash(value: Long)

object Cash:
  given Encoder[Cash] = deriveEncoder
  given Decoder[Cash] = deriveDecoder
