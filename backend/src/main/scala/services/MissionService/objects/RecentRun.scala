package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SlotNumber

final case class RecentRun(slot: SlotNumber, key: ActivityKey, startedAtMs: Long, outcome: RunResult)

object RecentRun:
  given Encoder[RecentRun] = deriveEncoder
  given Decoder[RecentRun] = deriveDecoder
