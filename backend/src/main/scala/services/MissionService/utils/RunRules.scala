package services.MissionService.utils

import services.MissionService.objects.*
import services.system.objects.{ApiError, ErrorCode}

/** Validate a small ordered transcript. Physics, input timing and rendering stay in Godot. */
private[MissionService] object RunRules:
  private val invalid = ApiError(ErrorCode.BadReport, "本局记录与目标不符，请重新挑战。")

  private[MissionService] def exactSet[A](actual: List[A], expected: List[A]): Boolean =
    actual.length == expected.length && actual.toSet == expected.toSet

  private[MissionService] def checkHeist(
    job: Heist, approach: Approach, log: List[Step]
  ): Either[ApiError, OutcomeRoute] =
    val direct = job.loud ++ job.shared
    approach match
      case Approach.Loud => Either.cond(log == direct, OutcomeRoute.Loud, invalid)
      case Approach.Quiet =>
        val (before, tail) = log.span(_ != Step.Alarm)
        if log == job.quiet ++ job.shared then Right(OutcomeRoute.Quiet)
        else if before.length < job.quiet.length && job.quiet.startsWith(before) && tail == (Step.Alarm :: direct)
        then Right(OutcomeRoute.Diverted)
        else Left(invalid)

  private[MissionService] def validate(
    active: ActiveRun, report: RunReport, clips: List[Highlight], book: RuleBook
  ): Either[ApiError, VerifiedOutcome] =
    val choice = active.choice
    def outcome(route: OutcomeRoute, ending: Option[Ending] = None): VerifiedOutcome =
      VerifiedOutcome(Campaign.key(choice), route, ending, clips.toSet)
    def standard(matches: Boolean): Either[ApiError, VerifiedOutcome] =
      Either.cond(matches, outcome(OutcomeRoute.Standard), invalid)
    def expected(id: EpisodeId, steps: List[Step]): Boolean =
      book.episodes.exists(ep => ep.id == id && ep.steps == steps)
    if active.version != book.version then
      Left(ApiError(ErrorCode.ContentChanged, "任务规则已更新，请放弃旧局后重新开始。", 409))
    else if clips.distinct.length != clips.length then Left(invalid)
    else (choice, report) match
      case (RunPlan.Standard(EpisodeId.M02), RunReport.Broadcast(targets, log)) =>
        standard(exactSet(targets, book.stars) && expected(EpisodeId.M02, log))
      case (RunPlan.Standard(EpisodeId.M23), RunReport.Squad(lanes)) =>
        standard(exactSet(lanes, Lane.values.toList))
      case (RunPlan.Standard(id), RunReport.Stages(log)) if id != EpisodeId.M02 && id != EpisodeId.M23 =>
        standard(expected(id, log))
      case (RunPlan.StarTrial(_), RunReport.Trial(targets)) =>
        standard(exactSet(targets, book.stars))
      case (RunPlan.Dual(id, approach), RunReport.Stages(log)) =>
        book.heists.find(_.id == id).toRight(invalid)
          .flatMap(job => checkHeist(job, approach, log)).map(route => outcome(route))
      case (RunPlan.Premiere(choice), RunReport.Release(ending)) if choice == ending =>
        Right(outcome(OutcomeRoute.Standard, Some(ending)))
      case _ => Left(invalid)
