package services.MissionService.utils

import services.MissionService.objects.*
import services.StudioService.objects.{Cash, Clout, Development, Grant}

/** Repeat runs keep a small stipend, never the first-clear bonus. */
private[MissionService] object Scoring:
  private[MissionService] def calculate(
    id: ActivityKey, first: Boolean, dev: Development, route: OutcomeRoute, highlights: Set[Highlight]
  ): Grant =
    val base =
      if !first then 35
      else id match
        case ActivityKey.Heist(_) | ActivityKey.Episode(EpisodeId.M24) => 520
        case _ if Campaign.mainStory(id) => 260
        case _ => 180
    val bonus = route match
      case OutcomeRoute.Quiet => 80
      case OutcomeRoute.Loud | OutcomeRoute.Standard | OutcomeRoute.Diverted => 0
    val audience = route match
      case OutcomeRoute.Loud => 65
      case OutcomeRoute.Diverted => 40
      case OutcomeRoute.Quiet | OutcomeRoute.Standard => 0
    val cash = (base + (if first then bonus else 0)) * (100 + 10 * dev.story.value) / 100
    val clout = ((if first then 60 else 12) + audience + highlights.size * 6) * (100 + 15 * dev.art.value) / 100
    Grant(Cash(cash), Clout(clout))

  private[MissionService] def offer(plan: RunPlan, history: History, dev: Development): PlanOffer =
    val key = Campaign.key(plan)
    val first = !history.cleared.contains(key)
    def quote(route: OutcomeRoute) = calculate(key, first, dev, route, Set.empty)
    plan match
      case RunPlan.Dual(_, Approach.Quiet) =>
        PlanOffer(plan, quote(OutcomeRoute.Quiet), Some(quote(OutcomeRoute.Diverted)))
      case RunPlan.Dual(_, Approach.Loud) =>
        PlanOffer(plan, quote(OutcomeRoute.Loud), None)
      case RunPlan.Standard(_) | RunPlan.StarTrial(_) | RunPlan.Premiere(_) =>
        PlanOffer(plan, quote(OutcomeRoute.Standard), None)

  private[MissionService] def settle(outcome: VerifiedOutcome, history: History, dev: Development): Settlement =
    val first = !history.cleared.contains(outcome.key)
    val grant = calculate(outcome.key, first, dev, outcome.route, outcome.highlights)
    Settlement(outcome, first, grant)
