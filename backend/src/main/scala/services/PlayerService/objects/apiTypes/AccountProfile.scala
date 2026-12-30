package services.PlayerService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.{AccountName, AccountRole}

final case class AccountProfile(name: Option[AccountName], role: AccountRole, invulnerable: Boolean, oneShot: Boolean)

object AccountProfile:
  given Encoder[AccountProfile] = deriveEncoder
  given Decoder[AccountProfile] = deriveDecoder
