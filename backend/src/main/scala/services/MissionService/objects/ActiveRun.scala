package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class ActiveRun(id: RunId, choice: RunPlan, version: RulesVersion)

object ActiveRun:
  given Encoder[ActiveRun] = deriveEncoder
  given Decoder[ActiveRun] = deriveDecoder
