package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class BoardEntry(key: ActivityKey, district: District, choice: BoardChoice)

object BoardEntry:
  given Encoder[BoardEntry] = deriveEncoder
  given Decoder[BoardEntry] = deriveDecoder
