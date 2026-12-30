package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class LedgerEntry(reason: LedgerReason, change: CashChange, earned: Clout, balance: Cash)

object LedgerEntry:
  given Encoder[LedgerEntry] = deriveEncoder
  given Decoder[LedgerEntry] = deriveDecoder
