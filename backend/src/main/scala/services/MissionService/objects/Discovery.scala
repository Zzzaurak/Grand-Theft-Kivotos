package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Discovery(id: TapeId, district: District)

object Discovery:
  given Encoder[Discovery] = deriveEncoder
  given Decoder[Discovery] = deriveDecoder
