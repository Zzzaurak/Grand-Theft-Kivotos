package services.PlayerService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.{GameSave, SessionToken}

final case class AccountSession(token: SessionToken, profile: AccountProfile, slots: List[GameSave])

object AccountSession:
  given Encoder[AccountSession] = deriveEncoder
  given Decoder[AccountSession] = deriveDecoder
