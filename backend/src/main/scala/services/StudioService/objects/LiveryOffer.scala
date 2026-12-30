package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class LiveryOffer(livery: Livery, price: Cash)

object LiveryOffer:
  given Encoder[LiveryOffer] = deriveEncoder
  given Decoder[LiveryOffer] = deriveDecoder
