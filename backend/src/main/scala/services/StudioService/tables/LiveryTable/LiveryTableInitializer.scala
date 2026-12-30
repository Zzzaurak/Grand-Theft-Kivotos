package services.StudioService.tables.LiveryTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object LiveryTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS garage_liveries (
      |  save_id UUID NOT NULL REFERENCES game_saves(save_id) ON DELETE CASCADE,
      |  vehicle TEXT NOT NULL CHECK (vehicle IN ('light','heavy','van','patrol','car','bike')),
      |  livery TEXT NOT NULL CHECK (livery IN ('stock','sakura','lagoon','voltage','midnight')),
      |  fitted BOOLEAN NOT NULL,
      |  PRIMARY KEY (save_id, vehicle, livery)
      |);
      |CREATE UNIQUE INDEX IF NOT EXISTS one_fitted_per_vehicle
      |  ON garage_liveries (save_id, vehicle) WHERE fitted""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
