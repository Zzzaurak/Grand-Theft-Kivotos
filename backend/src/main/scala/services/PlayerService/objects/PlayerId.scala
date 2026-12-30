package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.util.UUID

final case class PlayerId(value: UUID)

object PlayerId:
  given Encoder[PlayerId] = deriveEncoder
  given Decoder[PlayerId] = deriveDecoder
