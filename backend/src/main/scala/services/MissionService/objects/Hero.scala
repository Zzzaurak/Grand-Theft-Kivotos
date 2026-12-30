package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Hero:
  case Momoi, Midori, Yuzu, Arisu, Kei

object Hero:
  def toString(value: Hero): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, Hero] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown Hero")

  given Encoder[Hero] = Encoder.encodeString.contramap(toString)
  given Decoder[Hero] = Decoder.decodeString.emap(fromString)
