package services.MissionService.tables.FirstClearTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object FirstClearTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS first_clears (
      |  save_id UUID NOT NULL,
      |  activity TEXT NOT NULL,
      |  run_id UUID NOT NULL,
      |  PRIMARY KEY (save_id, activity),
      |  FOREIGN KEY (save_id, run_id, activity) REFERENCES mission_runs(save_id, run_id, activity) ON DELETE CASCADE
      |)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
