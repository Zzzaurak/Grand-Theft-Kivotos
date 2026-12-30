package services.StudioService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import java.sql.Connection
import services.system.api.APIMessage
import services.PlayerService.objects.ChangeStamp
import services.StudioService.objects.*
import services.StudioService.tables.LedgerEntryTable.LedgerEntryTable
import services.StudioService.tables.StudioTable.StudioTable
import services.StudioService.utils.StudioRules

/** Internal. Credit a validated mission or discovery in its caller's locked transaction. */
final case class ApplyRewardMessage(stamp: ChangeStamp, grant: Grant, reason: LedgerReason, admin: Boolean) extends APIMessage[StudioUpdate]:
  override def plan(connection: Connection): IO[StudioUpdate] =
    for
      current <- ReadProgressMessage(stamp.saveId, admin).plan(connection)
      update <- IO.fromEither(StudioRules.credit(current, grant, reason))
      _ <- StudioTable.save(connection, stamp.saveId, update.studio)
      _ <- LedgerEntryTable.append(connection, stamp.saveId, stamp.commandId, update.entry)
    yield update

object ApplyRewardMessage:
  given Encoder[ApplyRewardMessage] = deriveEncoder
  given Decoder[ApplyRewardMessage] = deriveDecoder
