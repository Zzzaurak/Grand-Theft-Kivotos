package services.MissionService.tables.TapeTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object TapeTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS tapes (
      |  save_id UUID NOT NULL REFERENCES game_saves(save_id) ON DELETE CASCADE,
      |  tape INTEGER NOT NULL CHECK (tape BETWEEN 1 AND 10),
      |  PRIMARY KEY(save_id, tape)
      |)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
