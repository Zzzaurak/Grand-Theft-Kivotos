package services.CareerService.utils

import cats.syntax.all.*
import services.CareerService.objects.*
import services.CareerService.objects.apiTypes.CareerResponse
import services.MissionService.objects.*
import services.MissionService.objects.apiTypes.ActivityCatalog
import services.StudioService.objects.{Cash, CashChange, Clout, LedgerReason, LedgerTotal}
import services.system.objects.{ApiError, ErrorCode}

/** Read-only projection over settled runs and booked entries. An unlocked
  * board or a free administrator entitlement is never a completion record.
  */
private[CareerService] object CareerRules:
  private[CareerService] val recentLimit = 7

  private def sum(amounts: List[BigInt]): Either[ApiError, Long] =
    val total = amounts.sum
    Either.cond(total.isValidLong, total.longValue, ApiError(ErrorCode.InvalidState, "累计金额超出统计范围。"))

  private def cashFlow(rows: List[LedgerTotal]): Either[ApiError, CashFlow] =
    val grouped = rows.groupBy(_.reason)
    for
      breakdown <- LedgerReason.values.toList.traverse { reason =>
        val entries = grouped.getOrElse(reason, Nil)
        for
          change <- sum(entries.map(entry => BigInt(entry.change.value)))
          earned <- sum(entries.map(entry => BigInt(entry.earned.value)))
        yield LedgerTotal(reason, CashChange(change), Clout(earned))
      }
      amounts = breakdown.map(entry => BigInt(entry.change.value))
      income <- sum(amounts.filter(_ > 0))
      spent <- sum(amounts.filter(_ < 0).map(-_))
      clout <- sum(breakdown.map(entry => BigInt(entry.earned.value)))
    yield CashFlow(Cash(income), Cash(spent), Cash(income - spent), Clout(clout), breakdown)

  private def runs(groups: List[RunTally], first: Long): RunTotals =
    val byStatus = groups.groupMapReduce(_.status)(_.count)(_ + _)
    val byRoute = groups.filter(_.status == RunStatus.Settled).groupMapReduce(_.route)(_.count)(_ + _)
    def count(route: OutcomeRoute) = byRoute.getOrElse(Some(route), 0L)
    val settled = byStatus.getOrElse(RunStatus.Settled, 0L)
    RunTotals(settled, first, settled - first, byStatus.getOrElse(RunStatus.Abandoned, 0L),
      byStatus.getOrElse(RunStatus.Active, 0L), count(OutcomeRoute.Quiet), count(OutcomeRoute.Loud), count(OutcomeRoute.Diverted))

  private def coverage(records: List[SlotRecords], catalog: ActivityCatalog): CollectionProgress =
    val cleared = records.flatMap(_.history.cleared).toSet
    val tapes = records.flatMap(_.history.tapes).toSet
    val endings = records.flatMap(_.history.endings).toSet
    CollectionProgress(
      Progress(cleared.intersect(catalog.activities).size, catalog.activities.size),
      Progress(cleared.intersect(catalog.mainStory).size, catalog.mainStory.size),
      Progress(tapes.intersect(catalog.tapes).size, catalog.tapes.size),
      Progress(endings.size, Ending.values.length)
    )

  private def stats(records: List[SlotRecords], catalog: ActivityCatalog): Either[ApiError, CareerStats] =
    // First-clear rewards belong to a slot; distinct activities belong to the account.
    val first = records.map(_.history.cleared.size.toLong).sum
    val totals = runs(records.flatMap(_.tallies), first)
    val recent = records.flatMap(_.recent).sortBy(row => (-row.startedAtMs, row.slot.value)).take(recentLimit)
    cashFlow(records.flatMap(_.ledger)).map(flow => CareerStats(coverage(records, catalog), totals, flow, recent))

  private def achievements(records: List[SlotRecords], overall: CareerStats): List[Achievement] =
    val cleared = records.flatMap(_.history.cleared).toSet
    val starMaps = cleared.collect { case ActivityKey.Stars(district) => district }
    val heists = records.flatMap(_.tallies).collect {
      case RunTally(ActivityKey.Heist(id), RunStatus.Settled, Some(route), n) if n > 0 => id -> route
    }
    val styles = Set(OutcomeRoute.Quiet, OutcomeRoute.Loud, OutcomeRoute.Diverted)
    val best = heists.groupMap(_._1)(_._2).values.map(_.toSet.intersect(styles).size).maxOption.getOrElse(0)
    Badge.values.toList.map { badge =>
      val goal = badge match
        case Badge.Debut      => Progress(overall.runs.settled, 1)
        case Badge.Faust      => Progress(if cleared.contains(ActivityKey.Episode(EpisodeId.Faust)) then 1 else 0, 1)
        case Badge.Stargazer  => Progress(starMaps.size, District.values.length)
        case Badge.Strategist => Progress(best, styles.size)
        case Badge.Collector  => overall.progress.tapes
        case Badge.Producer   => overall.progress.endings
        case Badge.Investor   => Progress(overall.economy.spent.value, 3000)
        case Badge.Legend     => overall.progress.activities
      Achievement(badge, goal.copy(current = goal.current.min(goal.target)), goal.current >= goal.target)
    }

  private[CareerService] def report(
    catalog: ActivityCatalog, records: List[SlotRecords], card: CareerCard
  ): Either[ApiError, CareerResponse] =
    for
      overall <- stats(records, catalog)
      slots <- records.traverse(row => stats(List(row), catalog).map(SlotSummary(row.slot, _)))
    yield CareerResponse(card, achievements(records, overall), overall, slots)

  private[CareerService] def authorize(card: CareerCard, earned: List[Achievement]): Either[ApiError, CareerCard] =
    Either.cond(card.badge.forall(id => earned.exists(entry => entry.badge == id && entry.unlocked)),
      card, ApiError(ErrorCode.Locked, "还未获得这个称号。", 403))
