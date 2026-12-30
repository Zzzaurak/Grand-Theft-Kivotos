package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum RunStatus:
  case Active, Settled, Abandoned

object RunStatus:
  def toString(value: RunStatus): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, RunStatus] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown RunStatus")

  given Encoder[RunStatus] = Encoder.encodeString.contramap(toString)
  given Decoder[RunStatus] = Decoder.decodeString.emap(fromString)
