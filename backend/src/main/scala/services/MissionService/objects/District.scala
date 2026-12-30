package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum District:
  case Sunny, Millennium, Abydos, Gehenna, Trinity, Eridu

object District:
  def toString(value: District): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, District] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown District")

  given Encoder[District] = Encoder.encodeString.contramap(toString)
  given Decoder[District] = Decoder.decodeString.emap(fromString)
