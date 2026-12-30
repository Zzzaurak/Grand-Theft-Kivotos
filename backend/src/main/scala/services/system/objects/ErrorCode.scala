package services.system.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum ErrorCode:
  case BadJson, BadInput, AuthRequired, NotFound, StaleSave, CommandReused, AlreadyRunning
  case NotActive, ContentChanged, Locked, BadReport, InvalidState, NoFunds, AtLimit
  case SlotsFull, Forbidden, Owned, InvalidLayout, NotOwned, Busy, ServerError

object ErrorCode:
  def toString(value: ErrorCode): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, ErrorCode] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown ErrorCode")

  given Encoder[ErrorCode] = Encoder.encodeString.contramap(toString)
  given Decoder[ErrorCode] = Decoder.decodeString.emap(fromString)
