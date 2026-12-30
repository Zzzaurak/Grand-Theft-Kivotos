package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class RuleBook(
  version: RulesVersion,
  episodes: List[Episode],
  heists: List[Heist],
  stars: List[TargetId],
  tapes: List[Discovery]
)

object RuleBook:
  given Encoder[RuleBook] = deriveEncoder
  given Decoder[RuleBook] = deriveDecoder
