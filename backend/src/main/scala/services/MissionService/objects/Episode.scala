package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class Episode(id: EpisodeId, district: District, steps: List[Step])

object Episode:
  given Encoder[Episode] = deriveEncoder
  given Decoder[Episode] = deriveDecoder
