package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Ending:
  case Chaos, Award, Together

object Ending:
  def toString(value: Ending): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, Ending] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown Ending")

  given Encoder[Ending] = Encoder.encodeString.contramap(toString)
  given Decoder[Ending] = Decoder.decodeString.emap(fromString)
