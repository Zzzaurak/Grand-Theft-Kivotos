package services.PlayerService.objects.apiTypes

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.PlayerService.objects.SessionToken

final case class CreateGuestResponse(token: SessionToken)

object CreateGuestResponse:
  given Encoder[CreateGuestResponse] = deriveEncoder
  given Decoder[CreateGuestResponse] = deriveDecoder
