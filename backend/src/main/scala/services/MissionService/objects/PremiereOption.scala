package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class PremiereOption(ending: Ending, missing: List[Requirement])

object PremiereOption:
  given Encoder[PremiereOption] = deriveEncoder
  given Decoder[PremiereOption] = deriveDecoder
