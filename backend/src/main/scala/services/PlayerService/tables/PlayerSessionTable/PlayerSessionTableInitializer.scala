package services.PlayerService.tables.PlayerSessionTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object PlayerSessionTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS player_sessions (
      |  token_hash TEXT PRIMARY KEY,
      |  player_id UUID NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
      |  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
      |)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
