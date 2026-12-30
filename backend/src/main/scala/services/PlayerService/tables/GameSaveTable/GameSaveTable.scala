package services.PlayerService.tables.GameSaveTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database
import java.sql.ResultSet
import java.util.UUID
import services.PlayerService.objects.*

object GameSaveTable:
  private def read(row: ResultSet): GameSave =
    GameSave(SaveId(row.getObject("save_id", classOf[UUID])),
      SlotNumber(row.getInt("slot")), SaveRevision(row.getLong("revision")))

  private val openSql =
    """INSERT INTO game_saves (save_id, player_id, slot) VALUES (?, ?, ?)
      |ON CONFLICT (player_id, slot) DO UPDATE SET slot = EXCLUDED.slot
      |RETURNING save_id, slot, revision""".stripMargin
  def open(connection: Connection, owner: PlayerId, slot: SlotNumber, newId: SaveId): IO[GameSave] =
    Database.query(connection, openSql, List(newId.value, owner.value, slot.value))(read)
      .flatMap(rows => IO.fromOption(rows.headOption)(IllegalStateException("Missing open result")))

  private val listSql = "SELECT save_id, slot, revision FROM game_saves WHERE player_id = ? ORDER BY slot"
  def list(connection: Connection, owner: PlayerId): IO[List[GameSave]] =
    Database.query(connection, listSql, List(owner.value))(read)

  private val lockAllSql =
    "SELECT save_id, slot, revision FROM game_saves WHERE player_id = ? ORDER BY slot FOR SHARE"
  def lockAll(connection: Connection, owner: PlayerId): IO[List[GameSave]] =
    Database.query(connection, lockAllSql, List(owner.value))(read)

  private val lockOwnedSql =
    "SELECT save_id, slot, revision FROM game_saves WHERE player_id = ? AND save_id = ? FOR UPDATE"
  def lockOwned(connection: Connection, owner: PlayerId, save: SaveId): IO[Option[GameSave]] =
    Database.query(connection, lockOwnedSql, List(owner.value, save.value))(read).map(_.headOption)

  private val advanceSql = "UPDATE game_saves SET revision = revision + 1 WHERE save_id = ? AND revision = ?"
  def advance(connection: Connection, save: SaveId, expected: SaveRevision): IO[Boolean] =
    Database.execute(connection, advanceSql, List(save.value, expected.value)).map(_ == 1)

  private val transferSql = "UPDATE game_saves SET player_id = ?, slot = ? WHERE save_id = ? AND player_id = ?"
  def transfer(connection: Connection, source: PlayerId, target: PlayerId, save: SaveId, slot: SlotNumber): IO[Unit] =
    Database.execute(connection, transferSql, List(target.value, slot.value, save.value, source.value))
      .flatMap(count => IO.raiseUnless(count == 1)(IllegalStateException("Lost guest save")))
