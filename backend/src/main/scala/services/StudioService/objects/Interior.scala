package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Interior(owned: Set[DecorId], displayed: List[DisplayItem])

object Interior:
  given Encoder[Interior] = deriveEncoder
  given Decoder[Interior] = deriveDecoder
