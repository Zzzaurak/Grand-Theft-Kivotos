package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Offer(track: ResearchTrack, current: ResearchLevel, price: Option[Cash])

object Offer:
  given Encoder[Offer] = deriveEncoder
  given Decoder[Offer] = deriveDecoder
