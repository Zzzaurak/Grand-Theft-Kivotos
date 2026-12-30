package services.MissionService.api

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
import services.MissionService.objects.*
import services.MissionService.tables.MissionRunTable.MissionRunTable
import services.MissionService.utils.{Campaign, HistoryReader}
import services.StudioService.api.ReadProgressMessage
import services.system.database.Resources
import services.MissionService.objects.apiTypes.StartRunResponse
import java.util.UUID
import services.system.objects.{ApiError, ErrorCode}

/** Start one eligible activity, pinning its plan and content edition. No client-supplied rewards. */
final case class StartRunMessage(playerId: PlayerId, stamp: ChangeStamp, choice: RunPlan, version: RulesVersion) extends APIMessage[StartRunResponse]:
  override def plan(connection: Connection): IO[StartRunResponse] =
    val request = Json.obj(productPrefix -> this.asJson)
    BeginChangeMessage(playerId, stamp, request).plan(connection).flatMap {
      case ChangeDecision.Replay(reply) => IO.fromEither(reply.as[StartRunResponse])
      case ChangeDecision.Accepted(revision) =>
        for
          active <- MissionRunTable.active(connection, stamp.saveId)
          _ <- IO.raiseWhen(active.nonEmpty)(ApiError(ErrorCode.AlreadyRunning, "有一局正在进行，请先继续或放弃。", 409))
          book <- Resources.read[RuleBook]("contract.json")
          account <- GetAccountMessage(playerId).plan(connection)
          admin = account.role == AccountRole.Admin
          history <- HistoryReader.read(connection, stamp.saveId)
          _ <- IO.raiseUnless(book.version == version)(ApiError(ErrorCode.ContentChanged, "委托版本不一致，请更新游戏。", 409))
          studio <- ReadProgressMessage(stamp.saveId, admin).plan(connection)
          available = Campaign.board(book, history, studio, admin)
          _ <- IO.raiseUnless(Campaign.canStart(available, choice))(ApiError(ErrorCode.Locked, "还没有满足这项委托的条件。"))
          run <- IO.blocking(ActiveRun(RunId(UUID.randomUUID()), choice, version))
          _ <- MissionRunTable.start(connection, stamp.saveId, Campaign.key(choice), run)
          response = StartRunResponse(revision, run)
          _ <- ConfirmChangeMessage(stamp, SavedCommand(request, response.asJson)).plan(connection)
        yield response
    }

object StartRunMessage:
  given Encoder[StartRunMessage] = deriveEncoder
  given Decoder[StartRunMessage] = deriveDecoder
