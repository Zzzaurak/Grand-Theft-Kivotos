package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Livery:
  case Stock, Sakura, Lagoon, Voltage, Midnight

object Livery:
  def toString(value: Livery): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, Livery] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown Livery")

  given Encoder[Livery] = Encoder.encodeString.contramap(toString)
  given Decoder[Livery] = Decoder.decodeString.emap(fromString)
