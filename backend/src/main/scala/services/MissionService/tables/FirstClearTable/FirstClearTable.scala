package services.MissionService.tables.FirstClearTable

import cats.effect.IO
import cats.syntax.all.*
import java.sql.Connection
import services.system.database.Database
import services.PlayerService.objects.SaveId
import services.MissionService.objects.{ActivityKey, RunId}

object FirstClearTable:
  private val listSql = "SELECT activity FROM first_clears WHERE save_id = ?"
  def list(connection: Connection, save: SaveId): IO[Set[ActivityKey]] =
    Database.query(connection, listSql, List(save.value))(row => ActivityKey.fromString(row.getString("activity")))
      .flatMap(rows => IO.fromEither(rows.sequence.leftMap(msg => IllegalStateException(msg)))).map(_.toSet)

  private val insertSql = "INSERT INTO first_clears(save_id, activity, run_id) VALUES (?, ?, ?)"
  def insert(connection: Connection, save: SaveId, key: ActivityKey, run: RunId): IO[Unit] =
    Database.execute(connection, insertSql, List(save.value, ActivityKey.toString(key), run.value)).void
