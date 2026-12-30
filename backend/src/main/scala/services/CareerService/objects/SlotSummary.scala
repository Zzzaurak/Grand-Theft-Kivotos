package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SlotNumber

final case class SlotSummary(slot: SlotNumber, stats: CareerStats)

object SlotSummary:
  given Encoder[SlotSummary] = deriveEncoder
  given Decoder[SlotSummary] = deriveDecoder
