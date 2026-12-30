package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class TapeId(value: Int)

object TapeId:
  given Encoder[TapeId] = deriveEncoder
  given Decoder[TapeId] = deriveDecoder
