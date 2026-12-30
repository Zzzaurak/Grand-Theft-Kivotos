package services.PlayerService.tables.PlayerTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object PlayerTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS players (
      |  player_id UUID PRIMARY KEY,
      |  joined_at TIMESTAMPTZ NOT NULL DEFAULT now()
      |)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
