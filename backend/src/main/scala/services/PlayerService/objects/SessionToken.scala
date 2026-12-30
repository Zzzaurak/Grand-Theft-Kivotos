package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class SessionToken(value: String)

object SessionToken:
  given Encoder[SessionToken] = deriveEncoder
  given Decoder[SessionToken] = deriveDecoder
