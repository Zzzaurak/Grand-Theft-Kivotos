package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Development(story: ResearchLevel, art: ResearchLevel, code: ResearchLevel, test: ResearchLevel)

object Development:
  given Encoder[Development] = deriveEncoder
  given Decoder[Development] = deriveDecoder
