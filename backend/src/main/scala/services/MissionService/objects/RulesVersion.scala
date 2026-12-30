package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class RulesVersion(value: Int)

object RulesVersion:
  given Encoder[RulesVersion] = deriveEncoder
  given Decoder[RulesVersion] = deriveDecoder
