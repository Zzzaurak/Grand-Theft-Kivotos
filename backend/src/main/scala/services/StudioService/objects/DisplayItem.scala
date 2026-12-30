package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class DisplayItem(item: DecorId, slot: DisplaySlot)

object DisplayItem:
  given Encoder[DisplayItem] = deriveEncoder
  given Decoder[DisplayItem] = deriveDecoder
