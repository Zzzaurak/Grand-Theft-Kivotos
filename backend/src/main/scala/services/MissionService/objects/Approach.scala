package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Approach:
  case Quiet, Loud

object Approach:
  def toString(value: Approach): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, Approach] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown Approach")

  given Encoder[Approach] = Encoder.encodeString.contramap(toString)
  given Decoder[Approach] = Decoder.decodeString.emap(fromString)
