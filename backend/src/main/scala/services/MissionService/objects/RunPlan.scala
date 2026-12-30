package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

enum RunPlan:
  case Standard(mission: EpisodeId)
  case Dual(mission: HeistId, approach: Approach)
  case StarTrial(district: District)
  case Premiere(ending: Ending)

object RunPlan:
  given Encoder[RunPlan] = deriveEncoder
  given Decoder[RunPlan] = deriveDecoder
