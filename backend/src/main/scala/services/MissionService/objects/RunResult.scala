package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

/** Only a completed run carries an actual settlement. */
enum RunResult:
  case Active, Abandoned
  case Settled(result: Settlement)

object RunResult:
  given Encoder[RunResult] = deriveEncoder
  given Decoder[RunResult] = deriveDecoder
