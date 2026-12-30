package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Highlight:
  case Streak, Driver, Link, Broadcast, Showdown

object Highlight:
  def toString(value: Highlight): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, Highlight] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown Highlight")

  given Encoder[Highlight] = Encoder.encodeString.contramap(toString)
  given Decoder[Highlight] = Decoder.decodeString.emap(fromString)
