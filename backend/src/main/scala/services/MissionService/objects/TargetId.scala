package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class TargetId(value: Int)

object TargetId:
  given Encoder[TargetId] = deriveEncoder
  given Decoder[TargetId] = deriveDecoder
