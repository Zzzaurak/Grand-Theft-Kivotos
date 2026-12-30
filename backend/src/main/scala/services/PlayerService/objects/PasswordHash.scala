package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class PasswordHash(salt: String, iterations: Int, digest: String)

object PasswordHash:
  given Encoder[PasswordHash] = deriveEncoder
  given Decoder[PasswordHash] = deriveDecoder
