package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class DecorId(value: Int)

object DecorId:
  given Encoder[DecorId] = deriveEncoder
  given Decoder[DecorId] = deriveDecoder
