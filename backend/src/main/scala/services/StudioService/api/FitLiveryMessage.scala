package services.StudioService.api

import cats.effect.IO
import services.PlayerService.api.GetAccountMessage
import services.PlayerService.objects.AccountRole
import io.circe.{Decoder, Encoder, Json}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import io.circe.syntax.*
import java.sql.Connection
import services.PlayerService.api.{BeginChangeMessage, ConfirmChangeMessage}
import services.PlayerService.objects.{ChangeDecision, ChangeStamp, PlayerId, SavedCommand}
import services.StudioService.objects.{GarageModel, Livery}
import services.StudioService.objects.apiTypes.PurchaseResponse
import services.StudioService.tables.LedgerEntryTable.LedgerEntryTable
import services.StudioService.tables.LiveryTable.LiveryTable
import services.StudioService.tables.StudioTable.StudioTable
import services.StudioService.utils.StudioRules
import services.system.api.APIMessage

/** Fit a finish to one garage model. Only a confirmed first purchase can debit the locked save. */
final case class FitLiveryMessage(
  playerId: PlayerId, stamp: ChangeStamp, vehicle: GarageModel, livery: Livery, purchase: Boolean
) extends APIMessage[PurchaseResponse]:
  override def plan(connection: Connection): IO[PurchaseResponse] =
    val request = Json.obj(productPrefix -> this.asJson)
    BeginChangeMessage(playerId, stamp, request).plan(connection).flatMap {
      case ChangeDecision.Replay(reply) => IO.fromEither(reply.as[PurchaseResponse])
      case ChangeDecision.Accepted(revision) =>
        for
          account <- GetAccountMessage(playerId).plan(connection)
          admin = account.role == AccountRole.Admin
          current <- ReadProgressMessage(stamp.saveId, admin).plan(connection)
          garage <- LiveryTable.list(connection, stamp.saveId).map(StudioRules.garage(_, admin))
          update <- IO.fromEither(StudioRules.fit(current, garage, vehicle, livery, purchase))
          _ <- LiveryTable.fit(connection, stamp.saveId, vehicle, livery)
          _ <- IO.whenA(update.entry.change.value != 0) {
            StudioTable.save(connection, stamp.saveId, update.studio) *>
              LedgerEntryTable.append(connection, stamp.saveId, stamp.commandId, update.entry)
          }
          response = PurchaseResponse(revision, update)
          _ <- ConfirmChangeMessage(stamp, SavedCommand(request, response.asJson)).plan(connection)
        yield response
    }

object FitLiveryMessage:
  given Encoder[FitLiveryMessage] = deriveEncoder
  given Decoder[FitLiveryMessage] = deriveDecoder
