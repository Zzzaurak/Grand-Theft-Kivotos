package services.MissionService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SaveRevision
import services.MissionService.objects.*

final case class StartRunResponse(revision: SaveRevision, run: ActiveRun)

object StartRunResponse:
  given Encoder[StartRunResponse] = deriveEncoder
  given Decoder[StartRunResponse] = deriveDecoder
