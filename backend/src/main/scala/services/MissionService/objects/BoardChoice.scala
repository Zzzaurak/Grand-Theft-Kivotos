package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

enum BoardChoice:
  case Locked(reasons: List[Blocker])
  case Available(options: List[PlanOffer])

object BoardChoice:
  given Encoder[BoardChoice] = deriveEncoder
  given Decoder[BoardChoice] = deriveDecoder
