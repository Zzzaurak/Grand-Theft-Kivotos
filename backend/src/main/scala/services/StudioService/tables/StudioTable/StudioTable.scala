package services.StudioService.tables.StudioTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database
import java.sql.ResultSet
import cats.syntax.all.*
import io.circe.parser.decode
import io.circe.syntax.*
import services.PlayerService.objects.SaveId
import services.StudioService.objects.*

object StudioTable:
  private def read(row: ResultSet): Either[io.circe.Error, Studio] =
    decode[Interior](row.getString("interior")).map { layout =>
      Studio(Cash(row.getLong("cash")), Clout(row.getLong("clout")),
        Development(ResearchLevel(row.getInt("story")), ResearchLevel(row.getInt("art")),
          ResearchLevel(row.getInt("code")), ResearchLevel(row.getInt("test"))), layout)
    }

  private val findSql = "SELECT cash, clout, story, art, code, test, interior FROM studios WHERE save_id = ?"
  def find(connection: Connection, save: SaveId): IO[Option[Studio]] =
    Database.query(connection, findSql, List(save.value))(read)
      .flatMap(rows => IO.fromEither(rows.headOption.sequence))

  private val saveSql =
    """INSERT INTO studios (save_id, cash, clout, story, art, code, test, interior)
      |VALUES (?, ?, ?, ?, ?, ?, ?, ?::jsonb)
      |ON CONFLICT (save_id) DO UPDATE SET cash = EXCLUDED.cash, clout = EXCLUDED.clout,
      |story = EXCLUDED.story, art = EXCLUDED.art, code = EXCLUDED.code, test = EXCLUDED.test,
      |interior = EXCLUDED.interior""".stripMargin
  def save(connection: Connection, id: SaveId, studio: Studio): IO[Unit] =
    val levels = studio.development
    Database.execute(connection, saveSql, List(id.value, studio.cash.value, studio.clout.value,
      levels.story.value, levels.art.value, levels.code.value, levels.test.value,
      studio.interior.asJson.noSpaces)).void
