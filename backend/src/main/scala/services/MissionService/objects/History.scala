package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class History(cleared: Set[ActivityKey], tapes: Set[TapeId], endings: Set[Ending])

object History:
  given Encoder[History] = deriveEncoder
  given Decoder[History] = deriveDecoder
