package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.StudioService.objects.Grant

/** Route-specific estimates before any performance highlights are earned. */
final case class PlanOffer(plan: RunPlan, reward: Grant, diverted: Option[Grant])

object PlanOffer:
  given Encoder[PlanOffer] = deriveEncoder
  given Decoder[PlanOffer] = deriveDecoder
