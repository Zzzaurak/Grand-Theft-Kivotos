package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Studio(cash: Cash, clout: Clout, development: Development, interior: Interior)

object Studio:
  given Encoder[Studio] = deriveEncoder
  given Decoder[Studio] = deriveDecoder
