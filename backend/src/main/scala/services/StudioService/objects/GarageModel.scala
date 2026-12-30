package services.StudioService.objects

import io.circe.{Decoder, Encoder}
import java.util.Locale

enum GarageModel:
  case Light, Heavy, Van, Patrol, Car, Bike

object GarageModel:
  def toString(value: GarageModel): String = value.toString.toLowerCase(Locale.ROOT)

  def fromString(raw: String): Either[String, GarageModel] =
    val key = raw.trim.toLowerCase(Locale.ROOT)
    values.find(value => toString(value) == key).toRight("Unknown GarageModel")

  given Encoder[GarageModel] = Encoder.encodeString.contramap(toString)
  given Decoder[GarageModel] = Decoder.decodeString.emap(fromString)
