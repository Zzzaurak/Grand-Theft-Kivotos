package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class RunTotals(
  settled: Long, firstClears: Long, replays: Long, abandoned: Long, active: Long,
  quiet: Long, loud: Long, diverted: Long
)

object RunTotals:
  given Encoder[RunTotals] = deriveEncoder
  given Decoder[RunTotals] = deriveDecoder
