package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import io.circe.Json

enum ChangeDecision:
  case Replay(reply: Json)
  case Accepted(revision: SaveRevision)

object ChangeDecision:
  given Encoder[ChangeDecision] = deriveEncoder
  given Decoder[ChangeDecision] = deriveDecoder
