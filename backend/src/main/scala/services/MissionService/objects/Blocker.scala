package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

enum Blocker:
  case Previous(key: ActivityKey)
  case Region(district: District)
  case Tapes(required: Int)
  case Away(hero: Hero)
  case CloutRequired(minimum: Int)

object Blocker:
  given Encoder[Blocker] = deriveEncoder
  given Decoder[Blocker] = deriveDecoder
