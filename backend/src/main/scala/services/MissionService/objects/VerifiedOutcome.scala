package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

/** Only mission logic constructs new outcomes. Stored responses still round-trip via Circe. */
final case class VerifiedOutcome private[MissionService] (
  key: ActivityKey,
  route: OutcomeRoute,
  ending: Option[Ending],
  highlights: Set[Highlight]
)

object VerifiedOutcome:
  given Encoder[VerifiedOutcome] = deriveEncoder
  given Decoder[VerifiedOutcome] = deriveDecoder
