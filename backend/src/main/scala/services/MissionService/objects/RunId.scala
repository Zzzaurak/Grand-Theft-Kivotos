package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.util.UUID

final case class RunId(value: UUID)

object RunId:
  given Encoder[RunId] = deriveEncoder
  given Decoder[RunId] = deriveDecoder
