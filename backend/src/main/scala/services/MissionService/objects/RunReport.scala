package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

enum RunReport:
  case Stages(steps: List[Step])
  case Trial(targets: List[TargetId])
  case Broadcast(targets: List[TargetId], steps: List[Step])
  case Squad(lanes: List[Lane])
  case Release(ending: Ending)

object RunReport:
  given Encoder[RunReport] = deriveEncoder
  given Decoder[RunReport] = deriveDecoder
