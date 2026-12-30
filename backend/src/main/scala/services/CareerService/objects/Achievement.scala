package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Achievement(badge: Badge, progress: Progress, unlocked: Boolean)

object Achievement:
  given Encoder[Achievement] = deriveEncoder
  given Decoder[Achievement] = deriveDecoder
