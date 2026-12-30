package services.PlayerService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum AccountRole:
  case Guest, Player, Admin

object AccountRole:
  def toString(role: AccountRole): String = role.toString.toLowerCase(Locale.ROOT)
  def fromString(raw: String): Either[String, AccountRole] =
    values.find(role => toString(role) == raw.trim.toLowerCase(Locale.ROOT)).toRight("Unknown AccountRole")

  given Encoder[AccountRole] = Encoder.encodeString.contramap(toString)
  given Decoder[AccountRole] = Decoder.decodeString.emap(fromString)
