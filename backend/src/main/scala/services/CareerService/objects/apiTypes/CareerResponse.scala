package services.CareerService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.CareerService.objects.{Achievement, CareerCard, CareerStats, SlotSummary}

final case class CareerResponse(
  card: CareerCard, achievements: List[Achievement], overall: CareerStats, slots: List[SlotSummary]
)

object CareerResponse:
  given Encoder[CareerResponse] = deriveEncoder
  given Decoder[CareerResponse] = deriveDecoder
