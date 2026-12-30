package services.MissionService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SaveRevision
import services.MissionService.objects.*
import services.StudioService.objects.StudioUpdate

final case class FinishRunResponse(
  revision: SaveRevision,
  result: Settlement,
  update: StudioUpdate,
  unlocked: List[ActivityKey]
)

object FinishRunResponse:
  given Encoder[FinishRunResponse] = deriveEncoder
  given Decoder[FinishRunResponse] = deriveDecoder
