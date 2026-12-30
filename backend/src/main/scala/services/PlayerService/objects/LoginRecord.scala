package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class LoginRecord(playerId: PlayerId, password: PasswordHash)

object LoginRecord:
  given Encoder[LoginRecord] = deriveEncoder
  given Decoder[LoginRecord] = deriveDecoder
