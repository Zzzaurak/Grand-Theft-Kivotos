package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.StudioService.objects.{Cash, Clout, LedgerTotal}

final case class CashFlow(
  income: Cash, spent: Cash, balance: Cash, clout: Clout, breakdown: List[LedgerTotal]
)

object CashFlow:
  given Encoder[CashFlow] = deriveEncoder
  given Decoder[CashFlow] = deriveDecoder
