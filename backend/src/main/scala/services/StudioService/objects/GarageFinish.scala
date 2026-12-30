package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class GarageFinish(vehicle: GarageModel, livery: Livery, fitted: Boolean)

object GarageFinish:
  given Encoder[GarageFinish] = deriveEncoder
  given Decoder[GarageFinish] = deriveDecoder
