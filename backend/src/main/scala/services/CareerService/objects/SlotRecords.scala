package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.MissionService.objects.{History, RecentRun, RunTally}
import services.PlayerService.objects.SlotNumber
import services.StudioService.objects.LedgerTotal

final case class SlotRecords(
  slot: SlotNumber, history: History, tallies: List[RunTally], ledger: List[LedgerTotal], recent: List[RecentRun]
)

object SlotRecords:
  given Encoder[SlotRecords] = deriveEncoder
  given Decoder[SlotRecords] = deriveDecoder
