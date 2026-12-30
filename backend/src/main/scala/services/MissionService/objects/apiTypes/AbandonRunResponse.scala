package services.MissionService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SaveRevision
import services.MissionService.objects.*

final case class AbandonRunResponse(revision: SaveRevision, abandoned: RunId)

object AbandonRunResponse:
  given Encoder[AbandonRunResponse] = deriveEncoder
  given Decoder[AbandonRunResponse] = deriveDecoder
