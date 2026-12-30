package services.MissionService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SaveRevision
import services.MissionService.objects.*
import services.StudioService.objects.StudioUpdate

final case class CollectTapeResponse(revision: SaveRevision, tape: TapeId, update: StudioUpdate, total: Int)

object CollectTapeResponse:
  given Encoder[CollectTapeResponse] = deriveEncoder
  given Decoder[CollectTapeResponse] = deriveDecoder
