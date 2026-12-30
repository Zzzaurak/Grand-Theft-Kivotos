package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Step:
  case Rally, Drive, Boss, Swap, Sprint, Wave, Stars
  case Meet, Duel, Bike, Circuit, Photo, Ride, Race
  case Escape, Paint, Drift, Puzzle, Tag, Collect, Escort
  case Chase, Snipe, Defend, Reach, Signal, Evade, Recall
  case Relay, Sync, Bridge, Split, Break, Patch, Finale
  case Cabinet, Jump, Stealth, Convoy, Disguise, Alarm, Mask, Vault

object Step:
  def toString(value: Step): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, Step] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown Step")

  given Encoder[Step] = Encoder.encodeString.contramap(toString)
  given Decoder[Step] = Decoder.decodeString.emap(fromString)
