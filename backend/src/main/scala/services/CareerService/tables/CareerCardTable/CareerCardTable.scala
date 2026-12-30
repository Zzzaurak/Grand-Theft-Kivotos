package services.CareerService.tables.CareerCardTable

import cats.effect.IO
import cats.syntax.all.*
import java.sql.Connection
import services.CareerService.objects.{Badge, CareerCard}
import services.MissionService.objects.Hero
import services.PlayerService.objects.PlayerId
import services.system.database.Database

object CareerCardTable:
  private val findSql = "SELECT hero, badge FROM career_cards WHERE player_id = ?"
  def find(connection: Connection, player: PlayerId): IO[Option[CareerCard]] =
    Database.query(connection, findSql, List(player.value)) { row =>
      for
        hero <- Hero.fromString(row.getString("hero"))
        badge <- Option(row.getString("badge")).traverse(Badge.fromString)
      yield CareerCard(hero, badge)
    }.flatMap(rows => IO.fromEither(rows.headOption.sequence.leftMap(IllegalStateException(_))))

  private val saveSql =
    """INSERT INTO career_cards (player_id, hero, badge) VALUES (?, ?, NULLIF(?, ''))
      |ON CONFLICT (player_id) DO UPDATE SET hero = EXCLUDED.hero, badge = EXCLUDED.badge""".stripMargin
  def save(connection: Connection, player: PlayerId, card: CareerCard): IO[Unit] =
    Database.execute(connection, saveSql,
      List(player.value, Hero.toString(card.hero), card.badge.fold("")(Badge.toString))).void
