package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum ResearchTrack:
  case Story, Art, Code, Test

object ResearchTrack:
  def toString(value: ResearchTrack): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, ResearchTrack] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown ResearchTrack")

  given Encoder[ResearchTrack] = Encoder.encodeString.contramap(toString)
  given Decoder[ResearchTrack] = Decoder.decodeString.emap(fromString)
