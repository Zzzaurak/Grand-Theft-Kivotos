package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Badge:
  case Debut, Faust, Stargazer, Strategist, Collector, Producer, Investor, Legend

object Badge:
  def toString(badge: Badge): String = badge.toString.toLowerCase(Locale.ROOT)
  def fromString(raw: String): Either[String, Badge] =
    values.find(badge => toString(badge) == raw.trim.toLowerCase(Locale.ROOT)).toRight("Unknown Badge")

  given Encoder[Badge] = Encoder.encodeString.contramap(toString)
  given Decoder[Badge] = Decoder.decodeString.emap(fromString)
