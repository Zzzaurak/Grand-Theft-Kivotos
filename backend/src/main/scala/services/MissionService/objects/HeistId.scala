package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum HeistId:
  case M05, M10, M14

object HeistId:
  def toString(value: HeistId): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, HeistId] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown HeistId")

  given Encoder[HeistId] = Encoder.encodeString.contramap(toString)
  given Decoder[HeistId] = Decoder.decodeString.emap(fromString)
