package services.MissionService.tables.TapeTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database
import services.PlayerService.objects.SaveId
import services.MissionService.objects.TapeId

object TapeTable:
  private val listSql = "SELECT tape FROM tapes WHERE save_id = ?"
  def list(connection: Connection, save: SaveId): IO[Set[TapeId]] =
    Database.query(connection, listSql, List(save.value))(row => TapeId(row.getInt("tape"))).map(_.toSet)

  private val insertSql = "INSERT INTO tapes (save_id, tape) VALUES (?, ?)"
  def insert(connection: Connection, save: SaveId, id: TapeId): IO[Unit] =
    Database.execute(connection, insertSql, List(save.value, id.value)).void
