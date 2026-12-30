package services.MissionService.tables.MissionRunTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database
import cats.syntax.all.*
import io.circe.parser.decode
import io.circe.syntax.*
import java.util.UUID
import services.MissionService.objects.*
import services.PlayerService.objects.{GameSave, SaveId}

object MissionRunTable:
  private val startSql =
    """INSERT INTO mission_runs(run_id,save_id,activity,plan,rules_version,status)
      |VALUES (?,?,?,?::jsonb,?,?)""".stripMargin
  def start(connection: Connection, save: SaveId, key: ActivityKey, run: ActiveRun): IO[Unit] =
    Database.execute(connection, startSql, List(run.id.value, save.value, ActivityKey.toString(key),
      run.choice.asJson.noSpaces, run.version.value, RunStatus.toString(RunStatus.Active))).void

  private val activeSql = "SELECT run_id, plan, rules_version FROM mission_runs WHERE save_id = ? AND status = 'active'"
  def active(connection: Connection, save: SaveId): IO[Option[ActiveRun]] =
    Database.query(connection, activeSql, List(save.value)) { row =>
      decode[RunPlan](row.getString("plan")).map(choice =>
        ActiveRun(RunId(row.getObject("run_id", classOf[UUID])), choice, RulesVersion(row.getInt("rules_version"))))
    }.flatMap(rows => IO.fromEither(rows.headOption.sequence))

  private val closeSql =
    """UPDATE mission_runs SET status = 'settled', settlement = ?::jsonb, ending = NULLIF(?, '')
      |WHERE save_id = ? AND run_id = ? AND status = 'active'""".stripMargin
  def close(connection: Connection, save: SaveId, run: RunId, settlement: Settlement): IO[Boolean] =
    Database.execute(connection, closeSql, List(settlement.asJson.noSpaces,
      settlement.outcome.ending.fold("")(Ending.toString), save.value, run.value)).map(_ == 1)

  private val abandonSql =
    "UPDATE mission_runs SET status = 'abandoned' WHERE save_id = ? AND run_id = ? AND status = 'active'"
  def abandon(connection: Connection, save: SaveId, run: RunId): IO[Boolean] =
    Database.execute(connection, abandonSql, List(save.value, run.value)).map(_ == 1)

  private val endingsSql = "SELECT DISTINCT ending FROM mission_runs WHERE save_id = ? AND ending IS NOT NULL"
  def endings(connection: Connection, save: SaveId): IO[Set[Ending]] =
    Database.query(connection, endingsSql, List(save.value))(row => Ending.fromString(row.getString("ending")))
      .flatMap(rows => IO.fromEither(rows.sequence.leftMap(msg => IllegalStateException(msg)))).map(_.toSet)

  private val talliesSql =
    """SELECT activity, status, settlement->'outcome'->>'route' AS route, count(*) AS runs
      |FROM mission_runs WHERE save_id = ?
      |GROUP BY activity, status, settlement->'outcome'->>'route'""".stripMargin
  def tallies(connection: Connection, save: SaveId): IO[List[RunTally]] =
    Database.query(connection, talliesSql, List(save.value)) { row =>
      for
        key <- ActivityKey.fromString(row.getString("activity"))
        status <- RunStatus.fromString(row.getString("status"))
        route <- Option(row.getString("route")).traverse(OutcomeRoute.fromString)
        _ <- Either.cond((status == RunStatus.Settled) == route.isDefined, (), "Invalid run route")
      yield RunTally(key, status, route, row.getLong("runs"))
    }.flatMap(rows => IO.fromEither(rows.sequence.leftMap(IllegalStateException(_))))

  private val recentSql =
    """SELECT activity, status, started_at, settlement FROM mission_runs
      |WHERE save_id = ? ORDER BY started_at DESC, run_id DESC LIMIT ?""".stripMargin
  def recent(connection: Connection, save: GameSave, limit: Int): IO[List[RecentRun]] =
    Database.query(connection, recentSql, List(save.saveId.value, limit)) { row =>
      for
        key <- ActivityKey.fromString(row.getString("activity"))
        status <- RunStatus.fromString(row.getString("status"))
        outcome <- status match
          case RunStatus.Active    => Right(RunResult.Active)
          case RunStatus.Abandoned => Right(RunResult.Abandoned)
          case RunStatus.Settled   =>
            decode[Settlement](row.getString("settlement")).leftMap(_.getMessage).map(RunResult.Settled(_))
      yield RecentRun(save.slot, key, row.getTimestamp("started_at").getTime, outcome)
    }.flatMap(rows => IO.fromEither(rows.sequence.leftMap(IllegalStateException(_))))
