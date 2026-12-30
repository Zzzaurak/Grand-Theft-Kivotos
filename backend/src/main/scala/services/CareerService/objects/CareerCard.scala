package services.CareerService.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import services.MissionService.objects.Hero

final case class CareerCard(hero: Hero, badge: Option[Badge])

object CareerCard:
  given Encoder[CareerCard] = deriveEncoder
  given Decoder[CareerCard] = deriveDecoder
