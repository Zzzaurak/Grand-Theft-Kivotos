package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum OutcomeRoute:
  case Standard, Quiet, Loud, Diverted

object OutcomeRoute:
  def toString(value: OutcomeRoute): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, OutcomeRoute] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown OutcomeRoute")

  given Encoder[OutcomeRoute] = Encoder.encodeString.contramap(toString)
  given Decoder[OutcomeRoute] = Decoder.decodeString.emap(fromString)
