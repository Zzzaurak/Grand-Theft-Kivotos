package services.StudioService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SaveRevision
import services.StudioService.objects.*

final case class StudioResponse(
  revision: SaveRevision,
  studio: Studio,
  offers: List[Offer],
  store: List[DecorOffer],
  recent: List[LedgerEntry],
  liveries: List[LiveryOffer],
  garage: List[GarageFinish]
)

object StudioResponse:
  given Encoder[StudioResponse] = deriveEncoder
  given Decoder[StudioResponse] = deriveDecoder
