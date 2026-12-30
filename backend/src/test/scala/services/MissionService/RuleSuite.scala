package services.MissionService

import io.circe.parser.decode
import io.circe.syntax.*
import java.util.UUID
import scala.compiletime.testing.typeCheckErrors
import services.MissionService.objects.*
import services.MissionService.utils.{Campaign, RunRules, Scoring}
import services.StudioService.objects.*
import services.system.database.Resources

final class RuleSuite extends munit.CatsEffectSuite:
  private val book = Resources.read[RuleBook]("contract.json")
  private val demoId = RunId(new UUID(0L, 2L))

  test("different IDs and economic measures cannot be accidentally interchanged") {
    assert(typeCheckErrors("val cost: Cash = Clout(12)").nonEmpty)
    assert(typeCheckErrors("val a: services.PlayerService.objects.SaveId = RunId(new UUID(0,0))").nonEmpty)
    assert(typeCheckErrors("val approved: VerifiedOutcome = RunReport.Stages(Nil)").nonEmpty)
    assert(typeCheckErrors("RunPlan.Dual(EpisodeId.M00, Approach.Quiet)").nonEmpty)
  }

  test("the content contract covers exactly the closed mission IDs") {
    book.map { rules =>
      assertEquals(rules.episodes.map(_.id).sortBy(_.ordinal), EpisodeId.values.toList)
      assertEquals(rules.heists.map(_.id).sortBy(_.ordinal), HeistId.values.toList)
      assertEquals(rules.stars.distinct.size, 12)
      assertEquals(rules.tapes.map(_.id).distinct.size, 10)
      assert(rules.episodes.forall(_.steps.nonEmpty))
      val plans = rules.episodes.map(ep => RunPlan.Standard(ep.id)) ++
        rules.heists.flatMap(job => Approach.values.toList.map(RunPlan.Dual(job.id, _))) ++
        District.values.toList.map(RunPlan.StarTrial(_)) ++ Ending.values.toList.map(RunPlan.Premiere(_))
      plans.foreach(plan => assertEquals(decode[RunPlan](plan.asJson.noSpaces), Right(plan)))
    }
  }

  test("a quiet job can switch before its last step, never after completing the approach") {
    book.map { rules =>
      rules.heists.foreach { job =>
        val quiet = ActiveRun(demoId, RunPlan.Dual(job.id, Approach.Quiet), rules.version)
        val loud = quiet.copy(choice = RunPlan.Dual(job.id, Approach.Loud))
        def check(run: ActiveRun, log: List[Step]) =
          RunRules.validate(run, RunReport.Stages(log), Nil, rules).map(_.route)
        val direct = job.loud ++ job.shared
        val stealth = job.quiet ++ job.shared
        assertEquals(check(quiet, stealth), Right(OutcomeRoute.Quiet))
        assertEquals(check(loud, direct), Right(OutcomeRoute.Loud))
        assert(check(loud, stealth).isLeft)
        assert(check(quiet, direct).isLeft)
        assert(check(quiet, stealth ++ direct).isLeft)
        assert(check(quiet, job.quiet ++ (Step.Alarm :: direct)).isLeft)
        job.quiet.indices.foreach { count =>
          assertEquals(check(quiet, job.quiet.take(count) ++ (Step.Alarm :: direct)), Right(OutcomeRoute.Diverted))
        }
      }
    }
  }

  test("a star round cannot replace the M02 story, and server edition must match") {
    book.map { rules =>
      val trial = ActiveRun(demoId, RunPlan.StarTrial(District.Sunny), rules.version)
      val m02 = trial.copy(choice = RunPlan.Standard(EpisodeId.M02))
      val report = RunReport.Trial(rules.stars)
      assert(RunRules.validate(trial, report, Nil, rules).isRight)
      assert(RunRules.validate(m02, report, Nil, rules).isLeft)
      assert(RunRules.validate(trial, report, List(Highlight.Link, Highlight.Link), rules).isLeft)
      assert(RunRules.validate(trial.copy(version = RulesVersion(-1)), report, Nil, rules).isLeft)
    }
  }

  test("M23 permits any interleaving but requires three distinct squads") {
    book.map { rules =>
      val run = ActiveRun(demoId, RunPlan.Standard(EpisodeId.M23), rules.version)
      Lane.values.toList.permutations.foreach { order =>
        assert(RunRules.validate(run, RunReport.Squad(order), Nil, rules).isRight)
      }
      val repeated = RunReport.Squad(List(Lane.Front, Lane.Air, Lane.Air))
      assert(RunRules.validate(run, repeated, Nil, rules).isLeft)
    }
  }

  test("route quotes match settlement after development rounding, on first clear and replay") {
    book.map { rules =>
      val zero = ResearchLevel(0)
      val dev = Development(ResearchLevel(2), ResearchLevel(3), zero, zero)
      rules.heists.foreach { job =>
        Approach.values.toList.foreach { approach =>
          val plan = RunPlan.Dual(job.id, approach)
          val run = ActiveRun(demoId, plan, rules.version)
          val key = Campaign.key(plan)
          List(Set.empty[ActivityKey], Set(key)).foreach { previous =>
            val history = History(previous, Set.empty, Set.empty)
            val quote = Scoring.offer(plan, history, dev)
            def payout(steps: List[Step]) =
              RunRules.validate(run, RunReport.Stages(steps ++ job.shared), Nil, rules)
                .map(Scoring.settle(_, history, dev).reward)
            val steps = if approach == Approach.Quiet then job.quiet else job.loud
            assertEquals(payout(steps), Right(quote.reward))
            assertEquals(quote.diverted, payout(Step.Alarm :: job.loud).toOption)
          }
        }
      }
    }
  }

  test("the world changes on the exact story chapter and keeps sandbox access after replay") {
    val start = History(Set.empty, Set.empty, Set.empty)
    val lost = start.copy(cleared = Set(ActivityKey.Episode(EpisodeId.M15)))
    val back = lost.copy(cleared = lost.cleared + ActivityKey.Episode(EpisodeId.M20))
    assertEquals(Campaign.world(start).districts, List(District.Sunny))
    assert(Campaign.world(lost).districts.contains(District.Eridu))
    assert(!Campaign.world(lost).party.contains(Hero.Kei))
    assert(Campaign.world(back).party.contains(Hero.Kei))
    assert(!Campaign.world(back).postgame)
    assert(Campaign.world(back.copy(cleared = back.cleared + ActivityKey.Premiere)).postgame)
  }

  test("the award and co-op ending have independent requirements, including the fifth tape") {
    val one = ResearchLevel(1)
    val two = ResearchLevel(2)
    val minimal = Development(one, one, one, one)
    val episodes = Set(EpisodeId.M23, EpisodeId.M24, EpisodeId.B01, EpisodeId.B02,
      EpisodeId.B03, EpisodeId.B04, EpisodeId.B05)
    val progress = History(episodes.map(ActivityKey.Episode(_)), (1 to 5).map(TapeId(_)).toSet, Set.empty)
    def unmet(history: History, dev: Development, choice: Ending): List[Requirement] =
      Campaign.endings(history, dev).filter(_.ending == choice).flatMap(_.missing)
    assertEquals(unmet(progress, minimal, Ending.Together), Nil)
    assertEquals(unmet(progress.copy(tapes = progress.tapes - TapeId(5)), minimal, Ending.Together),
      List(Requirement.Tapes))
    assertEquals(unmet(progress, minimal.copy(art = ResearchLevel(0)), Ending.Together),
      List(Requirement.Cooperation))
    assertEquals(unmet(progress, minimal.copy(code = two), Ending.Award), List(Requirement.Development))
    assertEquals(unmet(progress, minimal.copy(code = two, art = two), Ending.Award), Nil)
    val unfinished = progress.copy(cleared = progress.cleared - ActivityKey.Episode(EpisodeId.M24))
    assert(Campaign.endings(unfinished, minimal).forall(_.missing.contains(Requirement.FinalBoss)))
  }

  test("F01 needs the M03 survey, validates the heist order and keeps campaign progression independent") {
    book.map { rules =>
      val zero = ResearchLevel(0)
      val studio = Studio(Cash(0), Clout(0), Development(zero, zero, zero, zero), Interior(Set.empty, Nil))
      val before = History(Set(EpisodeId.M00, EpisodeId.M01, EpisodeId.M02).map(ActivityKey.Episode(_)), Set.empty, Set.empty)
      val after = before.copy(cleared = before.cleared + ActivityKey.Episode(EpisodeId.M03))
      val job = RunPlan.Standard(EpisodeId.Faust)
      val entry = ActivityKey.Episode(EpisodeId.Faust)
      val early = Campaign.board(rules, before, studio)
      val open = Campaign.board(rules, after, studio)
      assert(!Campaign.canStart(early, job))
      assert(Campaign.canStart(Campaign.board(rules, before, studio, admin = true), job))
      assert(Campaign.canStart(open, job))
      assert(Campaign.canStart(open, RunPlan.Standard(EpisodeId.M04)))
      assert(Campaign.unlocked(early, open).contains(entry))
      val run = ActiveRun(demoId, job, rules.version)
      val log = List(Step.Mask, Step.Vault, Step.Collect, Step.Wave, Step.Escape)
      val outcome = RunRules.validate(run, RunReport.Stages(log), Nil, rules)
      assertEquals(outcome.map(_.key), Right(entry))
      assert(RunRules.validate(run, RunReport.Stages(log.tail), Nil, rules).isLeft)
      assert(RunRules.validate(run, RunReport.Stages(log.reverse), Nil, rules).isLeft)
      val replay = after.copy(cleared = after.cleared + entry)
      assertEquals(outcome.map(Scoring.settle(_, after, studio.development).reward.cash), Right(Cash(180)))
      assertEquals(outcome.map(Scoring.settle(_, replay, studio.development).reward.cash), Right(Cash(35)))
    }
  }

  test("a locked board and a write request consult the same set of options") {
    book.map { rules =>
      val zero = ResearchLevel(0)
      val studio = Studio(Cash(0), Clout(0), Development(zero, zero, zero, zero), Interior(Set.empty, Nil))
      val board = Campaign.board(rules, History(Set.empty, Set.empty, Set.empty), studio)
      assertEquals(board.size, 53)
      assertEquals(board.take(26).map(e => ActivityKey.toString(e.key)), (0 to 25).map(i => f"m$i%02d").toList)
      board.foreach(e => assertEquals(decode[ActivityKey](e.key.asJson.noSpaces), Right(e.key)))
      assert(ActivityKey.fromString("stars-moon").isLeft)
      assert(ActivityKey.fromString("m26").isLeft)
      assertEquals(board.map(_.key).distinct.size, board.size)
      assert(Campaign.canStart(board, RunPlan.Standard(EpisodeId.M00)))
      assert(!Campaign.canStart(board, RunPlan.Dual(HeistId.M05, Approach.Loud)))
      assert(!Campaign.canStart(board, RunPlan.Premiere(Ending.Together)))
    }
  }
