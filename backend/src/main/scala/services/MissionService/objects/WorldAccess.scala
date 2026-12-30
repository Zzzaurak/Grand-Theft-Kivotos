package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class WorldAccess(districts: List[District], party: List[Hero], postgame: Boolean)

object WorldAccess:
  given Encoder[WorldAccess] = deriveEncoder
  given Decoder[WorldAccess] = deriveDecoder
