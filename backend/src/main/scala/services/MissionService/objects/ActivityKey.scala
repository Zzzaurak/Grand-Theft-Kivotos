package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

/** Durable identity for a board entry. A route or an ending is recorded separately on the run. */
enum ActivityKey:
  case Episode(id: EpisodeId)
  case Heist(id: HeistId)
  case Stars(district: District)
  case Premiere

object ActivityKey:
  def toString(value: ActivityKey): String = value match
    case Episode(id)     => EpisodeId.toString(id)
    case Heist(id)       => HeistId.toString(id)
    case Stars(district) => "stars-" + District.toString(district)
    case Premiere        => "m25"

  def fromString(raw: String): Either[String, ActivityKey] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    if key == "m25" then Right(Premiere)
    else if key.startsWith("stars-") then District.fromString(key.stripPrefix("stars-")).map(Stars(_))
    else EpisodeId.fromString(key).map(Episode(_)).orElse(HeistId.fromString(key).map(Heist(_)))
      .left.map(_ => "Unknown ActivityKey")

  given Encoder[ActivityKey] = Encoder.encodeString.contramap(toString)
  given Decoder[ActivityKey] = Decoder.decodeString.emap(fromString)
