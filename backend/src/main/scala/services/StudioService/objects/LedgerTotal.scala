package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class LedgerTotal(reason: LedgerReason, change: CashChange, earned: Clout)

object LedgerTotal:
  given Encoder[LedgerTotal] = deriveEncoder
  given Decoder[LedgerTotal] = deriveDecoder
