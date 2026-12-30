package services.StudioService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SaveRevision
import services.StudioService.objects.StudioUpdate

final case class PurchaseResponse(revision: SaveRevision, update: StudioUpdate)

object PurchaseResponse:
  given Encoder[PurchaseResponse] = deriveEncoder
  given Decoder[PurchaseResponse] = deriveDecoder
