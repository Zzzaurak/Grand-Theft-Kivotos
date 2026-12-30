package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class SlotNumber(value: Int)

object SlotNumber:
  given Encoder[SlotNumber] = deriveEncoder
  given Decoder[SlotNumber] = deriveDecoder
