package services.StudioService.api

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import cats.effect.IO
import services.PlayerService.api.GetAccountMessage
import services.PlayerService.objects.AccountRole
import java.sql.Connection
import services.system.api.APIMessage
import io.circe.Json
import io.circe.syntax.*
import services.PlayerService.api.{BeginChangeMessage, ConfirmChangeMessage}
import services.PlayerService.objects.{ChangeDecision, ChangeStamp, PlayerId, SavedCommand}
import services.StudioService.objects.*
import services.StudioService.objects.apiTypes.PurchaseResponse
import services.StudioService.tables.LedgerEntryTable.LedgerEntryTable
import services.StudioService.tables.StudioTable.StudioTable
import services.StudioService.utils.StudioRules

/** Invest in one track. Derive price and level exclusively from the locked workshop. */
final case class InvestDevelopmentMessage(playerId: PlayerId, stamp: ChangeStamp, track: ResearchTrack) extends APIMessage[PurchaseResponse]:
  override def plan(connection: Connection): IO[PurchaseResponse] =
    val request = Json.obj(productPrefix -> this.asJson)
    BeginChangeMessage(playerId, stamp, request).plan(connection).flatMap {
      case ChangeDecision.Replay(reply) => IO.fromEither(reply.as[PurchaseResponse])
      case ChangeDecision.Accepted(revision) =>
        for
          account <- GetAccountMessage(playerId).plan(connection)
          admin = account.role == AccountRole.Admin
          current <- ReadProgressMessage(stamp.saveId, admin).plan(connection)
          update <- IO.fromEither(StudioRules.invest(current, track))
          _ <- StudioTable.save(connection, stamp.saveId, update.studio)
          _ <- LedgerEntryTable.append(connection, stamp.saveId, stamp.commandId, update.entry)
          response = PurchaseResponse(revision, update)
          _ <- ConfirmChangeMessage(stamp, SavedCommand(request, response.asJson)).plan(connection)
        yield response
    }

object InvestDevelopmentMessage:
  given Encoder[InvestDevelopmentMessage] = deriveEncoder
  given Decoder[InvestDevelopmentMessage] = deriveDecoder
