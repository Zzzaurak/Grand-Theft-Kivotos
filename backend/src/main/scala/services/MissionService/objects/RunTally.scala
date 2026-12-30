package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class RunTally(key: ActivityKey, status: RunStatus, route: Option[OutcomeRoute], count: Long)

object RunTally:
  given Encoder[RunTally] = deriveEncoder
  given Decoder[RunTally] = deriveDecoder
