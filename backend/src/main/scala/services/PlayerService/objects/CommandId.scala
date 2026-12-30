package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.util.UUID

final case class CommandId(value: UUID)

object CommandId:
  given Encoder[CommandId] = deriveEncoder
  given Decoder[CommandId] = deriveDecoder
