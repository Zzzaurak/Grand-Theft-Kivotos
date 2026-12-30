package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class StudioUpdate(studio: Studio, entry: LedgerEntry)

object StudioUpdate:
  given Encoder[StudioUpdate] = deriveEncoder
  given Decoder[StudioUpdate] = deriveDecoder
