package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.StudioService.objects.Grant

final case class Settlement(outcome: VerifiedOutcome, first: Boolean, reward: Grant)

object Settlement:
  given Encoder[Settlement] = deriveEncoder
  given Decoder[Settlement] = deriveDecoder
