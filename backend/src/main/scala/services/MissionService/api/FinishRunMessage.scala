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
import services.MissionService.utils.{RunRules, Scoring}
import services.MissionService.objects.apiTypes.FinishRunResponse
import services.MissionService.tables.FirstClearTable.FirstClearTable
import services.StudioService.api.ApplyRewardMessage
import services.StudioService.objects.LedgerReason
import services.system.objects.{ApiError, ErrorCode}

/** Validate the current run, settle it and book first clear, reward, revision and retry receipt atomically. */
final case class FinishRunMessage(
  playerId: PlayerId,
  stamp: ChangeStamp,
  runId: RunId,
  report: RunReport,
  highlights: List[Highlight]
) extends APIMessage[FinishRunResponse]:
  override def plan(connection: Connection): IO[FinishRunResponse] =
    val request = Json.obj(productPrefix -> this.asJson)
    BeginChangeMessage(playerId, stamp, request).plan(connection).flatMap {
      case ChangeDecision.Replay(reply) => IO.fromEither(reply.as[FinishRunResponse])
      case ChangeDecision.Accepted(revision) =>
        for
          current <- MissionRunTable.active(connection, stamp.saveId)
          run <- IO.fromOption(current.filter(_.id == runId))(ApiError(ErrorCode.NotActive, "没有匹配的进行中任务。", 409))
          book <- Resources.read[RuleBook]("contract.json")
          account <- GetAccountMessage(playerId).plan(connection)
          admin = account.role == AccountRole.Admin
          history <- HistoryReader.read(connection, stamp.saveId)
          studio <- ReadProgressMessage(stamp.saveId, admin).plan(connection)
          outcome <- IO.fromEither(RunRules.validate(run, report, highlights, book))
          settlement = Scoring.settle(outcome, history, studio.development)
          closed <- MissionRunTable.close(connection, stamp.saveId, runId, settlement)
          _ <- IO.raiseUnless(closed)(ApiError(ErrorCode.NotActive, "本局已结算。", 409))
          _ <- IO.whenA(settlement.first)(FirstClearTable.insert(connection, stamp.saveId, outcome.key, runId))
          reason = if settlement.first then LedgerReason.FirstClear else LedgerReason.Replay
          update <- ApplyRewardMessage(stamp, settlement.reward, reason, admin).plan(connection)
          after = history.copy(cleared = history.cleared + outcome.key, endings = history.endings ++ outcome.ending)
          unlocked = Campaign.unlocked(Campaign.board(book, history, studio, admin), Campaign.board(book, after, update.studio, admin))
          response = FinishRunResponse(revision, settlement, update, unlocked)
          _ <- ConfirmChangeMessage(stamp, SavedCommand(request, response.asJson)).plan(connection)
        yield response
    }

object FinishRunMessage:
  given Encoder[FinishRunMessage] = deriveEncoder
  given Decoder[FinishRunMessage] = deriveDecoder
