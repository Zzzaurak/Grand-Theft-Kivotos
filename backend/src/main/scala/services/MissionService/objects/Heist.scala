package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Heist(
  id: HeistId,
  district: District,
  quiet: List[Step],
  loud: List[Step],
  shared: List[Step]
)

object Heist:
  given Encoder[Heist] = deriveEncoder
  given Decoder[Heist] = deriveDecoder
