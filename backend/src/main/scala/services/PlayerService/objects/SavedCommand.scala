package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import io.circe.Json

final case class SavedCommand(request: Json, reply: Json)

object SavedCommand:
  given Encoder[SavedCommand] = deriveEncoder
  given Decoder[SavedCommand] = deriveDecoder
