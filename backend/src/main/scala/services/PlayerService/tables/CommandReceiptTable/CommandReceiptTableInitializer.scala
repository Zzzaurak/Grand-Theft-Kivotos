package services.PlayerService.tables.CommandReceiptTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object CommandReceiptTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS command_receipts (
      |  save_id UUID NOT NULL REFERENCES game_saves(save_id) ON DELETE CASCADE,
      |  command_id UUID NOT NULL,
      |  request JSONB NOT NULL,
      |  reply JSONB NOT NULL,
      |  PRIMARY KEY (save_id, command_id)
      |)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
