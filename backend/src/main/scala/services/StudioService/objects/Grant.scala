package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Grant(cash: Cash, clout: Clout)

object Grant:
  given Encoder[Grant] = deriveEncoder
  given Decoder[Grant] = deriveDecoder
