package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum EpisodeId:
  case M00, M01, M02, M03, M04, M06, M07
  case M08, M09, M11, M12, M13, M15, M16
  case M17, M18, M19, M20, M21, M22, M23
  case M24, B01, B02, B03, B04, B05, Cycle
  case Drift, Escort, Arcade, Secret, E01, E02, E03
  case E04, E05, E06, E07, E08, E09, E10, Faust

object EpisodeId:
  def toString(value: EpisodeId): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, EpisodeId] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown EpisodeId")

  given Encoder[EpisodeId] = Encoder.encodeString.contramap(toString)
  given Decoder[EpisodeId] = Decoder.decodeString.emap(fromString)
