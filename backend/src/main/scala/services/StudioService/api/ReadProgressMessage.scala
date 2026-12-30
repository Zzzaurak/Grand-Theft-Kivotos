package services.StudioService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.APIMessage
import services.PlayerService.objects.SaveId
import services.StudioService.objects.{DecorOffer, Studio}
import services.system.database.Resources
import services.StudioService.tables.StudioTable.StudioTable
import services.StudioService.utils.StudioRules

/** Resolve the initial development state for a new campaign. Internal callers already hold the save lock. */
final case class ReadProgressMessage(saveId: SaveId, admin: Boolean) extends APIMessage[Studio]:
  override def plan(connection: Connection): IO[Studio] =
    for
      row <- StudioTable.find(connection, saveId)
      studio = row.getOrElse(StudioRules.initial)
      visible <- if admin then Resources.read[List[DecorOffer]]("decor.json").map(StudioRules.unlocked(studio, _))
                 else IO.pure(studio)
    yield visible

object ReadProgressMessage:
  given Encoder[ReadProgressMessage] = deriveEncoder
  given Decoder[ReadProgressMessage] = deriveDecoder
