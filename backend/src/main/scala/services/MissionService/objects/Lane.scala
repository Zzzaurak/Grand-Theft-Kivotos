package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Lane:
  case Front, Air, Link

object Lane:
  def toString(value: Lane): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, Lane] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown Lane")

  given Encoder[Lane] = Encoder.encodeString.contramap(toString)
  given Decoder[Lane] = Decoder.decodeString.emap(fromString)
