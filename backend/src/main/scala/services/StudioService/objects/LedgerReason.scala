package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum LedgerReason:
  case FirstClear, Replay, Tape, Research, Decor, Livery

object LedgerReason:
  def toString(value: LedgerReason): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, LedgerReason] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown LedgerReason")

  given Encoder[LedgerReason] = Encoder.encodeString.contramap(toString)
  given Decoder[LedgerReason] = Decoder.decodeString.emap(fromString)
