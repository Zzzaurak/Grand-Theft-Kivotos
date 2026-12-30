package services.PlayerService.tables.GameSaveTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object GameSaveTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS game_saves (
      |  save_id UUID PRIMARY KEY,
      |  player_id UUID NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
      |  slot INTEGER NOT NULL CHECK (slot BETWEEN 1 AND 3),
      |  revision BIGINT NOT NULL DEFAULT 0 CHECK (revision >= 0),
      |  UNIQUE (player_id, slot)
      |)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
