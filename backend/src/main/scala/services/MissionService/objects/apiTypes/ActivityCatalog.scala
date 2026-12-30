package services.MissionService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.MissionService.objects.{ActivityKey, TapeId}

final case class ActivityCatalog(
  activities: Set[ActivityKey], mainStory: Set[ActivityKey], tapes: Set[TapeId]
)

object ActivityCatalog:
  given Encoder[ActivityCatalog] = deriveEncoder
  given Decoder[ActivityCatalog] = deriveDecoder
