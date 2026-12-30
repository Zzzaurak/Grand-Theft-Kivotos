package services.PlayerService.tables.PlayerTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database
import services.PlayerService.objects.PlayerId

object PlayerTable:
  private val insertSql = "INSERT INTO players (player_id) VALUES (?)"
  def insert(connection: Connection, id: PlayerId): IO[Unit] =
    Database.execute(connection, insertSql, List(id.value)).void

  private val lockSql = "SELECT player_id FROM players WHERE player_id = ? FOR NO KEY UPDATE"
  def lock(connection: Connection, id: PlayerId): IO[Unit] =
    Database.query(connection, lockSql, List(id.value))(_ => ())
      .flatMap(rows => IO.raiseWhen(rows.isEmpty)(IllegalStateException("Missing account owner")))
