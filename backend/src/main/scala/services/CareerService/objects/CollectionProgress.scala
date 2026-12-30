package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class CollectionProgress(
  activities: Progress, mainStory: Progress, tapes: Progress, endings: Progress
)

object CollectionProgress:
  given Encoder[CollectionProgress] = deriveEncoder
  given Decoder[CollectionProgress] = deriveDecoder
