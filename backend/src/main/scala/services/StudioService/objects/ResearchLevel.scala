package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class ResearchLevel(value: Int)

object ResearchLevel:
  given Encoder[ResearchLevel] = deriveEncoder
  given Decoder[ResearchLevel] = deriveDecoder
