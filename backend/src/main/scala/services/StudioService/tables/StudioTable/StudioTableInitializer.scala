package services.StudioService.tables.StudioTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object StudioTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS studios (
      |  save_id UUID PRIMARY KEY REFERENCES game_saves(save_id) ON DELETE CASCADE,
      |  cash BIGINT NOT NULL CHECK (cash >= 0),
      |  clout BIGINT NOT NULL CHECK (clout >= 0),
      |  story INTEGER NOT NULL CHECK (story BETWEEN 0 AND 3),
      |  art INTEGER NOT NULL CHECK (art BETWEEN 0 AND 3),
      |  code INTEGER NOT NULL CHECK (code BETWEEN 0 AND 3),
      |  test INTEGER NOT NULL CHECK (test BETWEEN 0 AND 3),
      |  interior JSONB NOT NULL
      |)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
