package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class CashChange(value: Long)

object CashChange:
  given Encoder[CashChange] = deriveEncoder
  given Decoder[CashChange] = deriveDecoder
