package services.CareerService.tables.CareerCardTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object CareerCardTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS career_cards (
      |  player_id UUID PRIMARY KEY REFERENCES accounts(player_id) ON DELETE CASCADE,
      |  hero TEXT NOT NULL CHECK (hero IN ('momoi','midori','yuzu','arisu','kei')),
      |  badge TEXT CHECK (badge IN ('debut','faust','stargazer','strategist','collector','producer','investor','legend'))
      |)""".stripMargin
  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
