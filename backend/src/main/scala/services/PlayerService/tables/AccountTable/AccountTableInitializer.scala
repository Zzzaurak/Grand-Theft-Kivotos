package services.PlayerService.tables.AccountTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object AccountTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS accounts (
      |  player_id UUID PRIMARY KEY REFERENCES players(player_id) ON DELETE CASCADE,
      |  username TEXT NOT NULL UNIQUE CHECK (username ~ '^[a-z0-9_]{3,24}$'),
      |  salt TEXT NOT NULL,
      |  iterations INTEGER NOT NULL CHECK (iterations > 0),
      |  digest TEXT NOT NULL,
      |  role TEXT NOT NULL CHECK (role IN ('player','admin')),
      |  invulnerable BOOLEAN NOT NULL DEFAULT FALSE,
      |  one_shot BOOLEAN NOT NULL DEFAULT FALSE,
      |  CHECK ((username = 'zzzaurak') = (role = 'admin')),
      |  CHECK (role = 'admin' OR NOT (invulnerable OR one_shot))
      |)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
