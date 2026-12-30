package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum DisplaySlot:
  case A, B, C, D, E, F

object DisplaySlot:
  def toString(value: DisplaySlot): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, DisplaySlot] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown DisplaySlot")

  given Encoder[DisplaySlot] = Encoder.encodeString.contramap(toString)
  given Decoder[DisplaySlot] = Decoder.decodeString.emap(fromString)
