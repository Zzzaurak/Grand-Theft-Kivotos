package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class AccountName(value: String)

object AccountName:
  given Encoder[AccountName] = deriveEncoder
  given Decoder[AccountName] = deriveDecoder
