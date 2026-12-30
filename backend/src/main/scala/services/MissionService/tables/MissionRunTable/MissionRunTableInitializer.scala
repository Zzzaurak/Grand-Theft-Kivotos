package services.MissionService.tables.MissionRunTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object MissionRunTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS mission_runs (
      |  run_id UUID PRIMARY KEY,
      |  save_id UUID NOT NULL REFERENCES game_saves(save_id) ON DELETE CASCADE,
      |  activity TEXT NOT NULL,
      |  plan JSONB NOT NULL,
      |  rules_version INTEGER NOT NULL,
      |  status TEXT NOT NULL CHECK(status IN ('active', 'settled', 'abandoned')),
      |  settlement JSONB,
      |  ending TEXT CHECK (ending IN ('chaos','award','together')),
      |  started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      |  CHECK ((status = 'settled') = (settlement IS NOT NULL)),
      |  CHECK (ending IS NULL OR (activity = 'm25' AND status = 'settled')),
      |  UNIQUE (save_id, run_id, activity)
      |);
      |CREATE UNIQUE INDEX IF NOT EXISTS single_active_run ON mission_runs (save_id) WHERE status = 'active';
      |CREATE INDEX IF NOT EXISTS completed_endings ON mission_runs (save_id,ending) WHERE ending IS NOT NULL;
      |CREATE INDEX IF NOT EXISTS run_history ON mission_runs (save_id, started_at DESC, run_id DESC)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
