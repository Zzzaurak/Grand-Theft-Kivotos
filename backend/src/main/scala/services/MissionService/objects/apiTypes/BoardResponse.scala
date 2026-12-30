package services.MissionService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SaveRevision
import services.MissionService.objects.*

final case class BoardResponse(
  revision: SaveRevision,
  version: RulesVersion,
  history: History,
  access: WorldAccess,
  entries: List[BoardEntry],
  premiere: List[PremiereOption],
  active: Option[ActiveRun]
)

object BoardResponse:
  given Encoder[BoardResponse] = deriveEncoder
  given Decoder[BoardResponse] = deriveDecoder
