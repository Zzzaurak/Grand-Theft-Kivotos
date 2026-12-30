package services.MissionService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.MissionService.objects.*
import services.MissionService.objects.apiTypes.ActivityCatalog
import services.MissionService.utils.Campaign
import services.system.api.NoRequestMessage
import services.system.database.Resources

/** Internal. Use the same catalog and campaign ordering as the mission board,
  * including the six star trials and the single premiere with multiple endings.
  */
final case class ReadActivityCatalogMessage() extends NoRequestMessage[ActivityCatalog]:
  override def plan(connection: Connection): IO[ActivityCatalog] =
    Resources.read[RuleBook]("contract.json").map { book =>
      val episodes = book.episodes.map(item => ActivityKey.Episode(item.id))
      val heists = book.heists.map(item => ActivityKey.Heist(item.id))
      val trials = District.values.toList.map(ActivityKey.Stars(_))
      val all = (episodes ++ heists ++ trials).toSet + ActivityKey.Premiere
      ActivityCatalog(all, all.filter(Campaign.mainStory), book.tapes.map(_.id).toSet)
    }

object ReadActivityCatalogMessage:
  given Encoder[ReadActivityCatalogMessage] = deriveEncoder
  given Decoder[ReadActivityCatalogMessage] = deriveDecoder
