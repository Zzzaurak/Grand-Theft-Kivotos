package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.MissionService.objects.RecentRun

final case class CareerStats(
  progress: CollectionProgress, runs: RunTotals, economy: CashFlow, recent: List[RecentRun]
)

object CareerStats:
  given Encoder[CareerStats] = deriveEncoder
  given Decoder[CareerStats] = deriveDecoder
