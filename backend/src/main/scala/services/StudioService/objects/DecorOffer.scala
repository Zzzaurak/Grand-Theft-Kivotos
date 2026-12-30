package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class DecorOffer(item: DecorId, price: Cash)

object DecorOffer:
  given Encoder[DecorOffer] = deriveEncoder
  given Decoder[DecorOffer] = deriveDecoder
