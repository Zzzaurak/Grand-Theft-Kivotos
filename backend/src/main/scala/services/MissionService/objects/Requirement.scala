package services.MissionService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum Requirement:
  case Development, Personal, Tapes, Cooperation, FinalBoss

object Requirement:
  def toString(value: Requirement): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, Requirement] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown Requirement")

  given Encoder[Requirement] = Encoder.encodeString.contramap(toString)
  given Decoder[Requirement] = Decoder.decodeString.emap(fromString)
