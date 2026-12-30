package services.MissionService.utils

import services.MissionService.objects.*
import services.MissionService.objects.ActivityKey.{Episode as episode, Heist as job, Stars as trial}
import services.MissionService.objects.EpisodeId.*
import services.StudioService.objects.{Development, Studio}
import services.system.objects.{ApiError, ErrorCode}

/** Campaign rules are pure. Both the board and StartRun use these choices. */
private[MissionService] object Campaign:
  private val last = ActivityKey.Premiere
  private val sequence =
    List(M00, M01, M02, M03, M04).map(episode(_)) ++ List(job(HeistId.M05)) ++
    List(M06, M07, M08, M09).map(episode(_)) ++ List(job(HeistId.M10)) ++
    List(M11, M12, M13).map(episode(_)) ++ List(job(HeistId.M14)) ++
    List(M15, M16, M17, M18, M19, M20, M21, M22, M23, M24).map(episode(_)) ++ List(last)
  private val personal = Set(EpisodeId.B01, EpisodeId.B02, EpisodeId.B03, EpisodeId.B04, EpisodeId.B05)

  private[MissionService] def mainStory(key: ActivityKey): Boolean = sequence.contains(key)

  private[MissionService] def key(plan: RunPlan): ActivityKey = plan match
    case RunPlan.Standard(id)   => episode(id)
    case RunPlan.Dual(id, _)    => job(id)
    case RunPlan.StarTrial(map) => trial(map)
    case RunPlan.Premiere(_)    => last

  private[MissionService] def world(history: History): WorldAccess =
    val done = history.cleared
    val districts = District.values.toList.filter {
      case District.Sunny      => true
      case District.Abydos     => done.contains(episode(EpisodeId.M02))
      case District.Gehenna    => done.contains(episode(EpisodeId.M03))
      case District.Trinity    => done.contains(job(HeistId.M05))
      case District.Millennium => done.contains(job(HeistId.M10))
      case District.Eridu      => done.contains(episode(EpisodeId.M15))
    }
    val missing = done.contains(episode(EpisodeId.M15)) && !done.contains(episode(EpisodeId.M20))
    WorldAccess(districts, Hero.values.toList.filterNot(hero => missing && hero == Hero.Kei), done.contains(last))

  private[MissionService] def endings(history: History, dev: Development): List[PremiereOption] =
    val levels = List(dev.story, dev.art, dev.code, dev.test).map(_.value)
    val finalBoss = Option.unless(history.cleared.contains(episode(EpisodeId.M24)))(Requirement.FinalBoss)
    val developed = Option.when(levels.sum < 6)(Requirement.Development)
    val friends = Option.unless(personal.forall(p => history.cleared.contains(episode(p))))(Requirement.Personal)
    val collection = Option.when(history.tapes.size < 5)(Requirement.Tapes)
    val agreement = Option.unless(levels.forall(_ >= 1) && history.cleared.contains(episode(EpisodeId.M23)))(
      Requirement.Cooperation)
    List(
      PremiereOption(Ending.Chaos, finalBoss.toList),
      PremiereOption(Ending.Award, List(finalBoss, developed).flatten),
      PremiereOption(Ending.Together, List(finalBoss, friends, collection, agreement).flatten)
    )

  private[MissionService] def premiere(history: History, dev: Development, admin: Boolean): List[PremiereOption] =
    if admin then Ending.values.toList.map(PremiereOption(_, Nil)) else endings(history, dev)

  private[MissionService] def access(history: History, admin: Boolean): WorldAccess =
    if admin then WorldAccess(District.values.toList, Hero.values.toList, true) else world(history)

  private[MissionService] def extra(id: EpisodeId, history: History, studio: Studio, access: WorldAccess): List[Blocker] =
    val star = id match
      case EpisodeId.B01 | EpisodeId.B02 | EpisodeId.B03 | EpisodeId.B04 | EpisodeId.B05 => 80
      case EpisodeId.E09 | EpisodeId.E10 => 180
      case _ => 0
    List(
      Option.when(id == EpisodeId.Faust && !history.cleared.contains(episode(M03)))(Blocker.Previous(episode(M03))),
      Option.when(id == EpisodeId.Secret && history.tapes.size < 10)(Blocker.Tapes(10)),
      Option.when(id == EpisodeId.B05 && !access.party.contains(Hero.Kei))(Blocker.Away(Hero.Kei)),
      Option.when(studio.clout.value < star)(Blocker.CloutRequired(star))
    ).flatten

  private[MissionService] def board(book: RuleBook, history: History, studio: Studio, admin: Boolean = false): List[BoardEntry] =
    val access = world(history)
    def entry(
      id: ActivityKey, district: District, options: List[RunPlan], extraLocks: List[Blocker]
    ): BoardEntry =
      val index = sequence.indexOf(id)
      val unmet = sequence.take(index.max(0)).find(k => !history.cleared.contains(k)).map(Blocker.Previous(_))
      val region = Option.unless(access.districts.contains(district))(Blocker.Region(district))
      val blockers = unmet.toList ++ region.toList ++ extraLocks
      val choice = if !admin && blockers.nonEmpty then BoardChoice.Locked(blockers)
        else BoardChoice.Available(options.map(Scoring.offer(_, history, studio.development)))
      BoardEntry(id, district, choice)
    val episodes = book.episodes.map { ep =>
      entry(episode(ep.id), ep.district, List(RunPlan.Standard(ep.id)), extra(ep.id, history, studio, access))
    }
    val heists = book.heists.map { heist =>
      entry(job(heist.id), heist.district, Approach.values.toList.map(RunPlan.Dual(heist.id, _)), Nil)
    }
    val trials = District.values.toList.map { map =>
      entry(trial(map), map, List(RunPlan.StarTrial(map)), Nil)
    }
    val options = premiere(history, studio.development, admin).collect {
      case PremiereOption(ending, Nil) => RunPlan.Premiere(ending)
    }
    val screening = entry(last, District.Sunny, options, Nil)
    (episodes ++ heists ++ trials :+ screening).sortBy { item =>
      val index = sequence.indexOf(item.key)
      (if index < 0 then sequence.size else index, ActivityKey.toString(item.key))
    }

  private[MissionService] def canStart(entries: List[BoardEntry], requested: RunPlan): Boolean =
    entries.exists(_.choice match
      case BoardChoice.Locked(_)          => false
      case BoardChoice.Available(options) => options.exists(_.plan == requested)
    )

  private[MissionService] def unlocked(before: List[BoardEntry], after: List[BoardEntry]): List[ActivityKey] =
    def available(entries: List[BoardEntry]): List[ActivityKey] =
      entries.collect { case BoardEntry(id, _, BoardChoice.Available(_)) => id }
    available(after).diff(available(before))

  private[MissionService] def discovery(book: RuleBook, history: History, tape: TapeId): Either[ApiError, Discovery] =
    for
      item <- book.tapes.find(_.id == tape).toRight(ApiError(ErrorCode.BadInput, "未知卡带编号。"))
      _ <- Either.cond(world(history).districts.contains(item.district), (),
        ApiError(ErrorCode.Locked, "这个街区还未开放。"))
      _ <- Either.cond(!history.tapes.contains(tape), (), ApiError(ErrorCode.Owned, "这张卡带已经入库。"))
    yield item
