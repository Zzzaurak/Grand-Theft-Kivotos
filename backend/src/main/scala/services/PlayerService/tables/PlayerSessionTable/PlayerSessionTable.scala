package services.PlayerService.tables.PlayerSessionTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database
import java.nio.charset.StandardCharsets.UTF_8
import java.security.MessageDigest
import java.util.{HexFormat, UUID}
import services.PlayerService.objects.{PlayerId, SessionToken}

object PlayerSessionTable:
  private def hash(token: SessionToken): String =
    HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(token.value.getBytes(UTF_8)))

  private val insertSql = "INSERT INTO player_sessions (token_hash, player_id) VALUES (?, ?)"
  def insert(connection: Connection, id: PlayerId, token: SessionToken): IO[Unit] =
    Database.execute(connection, insertSql, List(hash(token), id.value)).void

  private val resolveSql = "SELECT player_id FROM player_sessions WHERE token_hash = ? FOR UPDATE"
  def resolve(connection: Connection, token: SessionToken): IO[Option[PlayerId]] =
    Database.query(connection, resolveSql, List(hash(token)))(
      row => PlayerId(row.getObject("player_id", classOf[UUID]))
    ).map(_.headOption)

  private val revokeSql = "DELETE FROM player_sessions WHERE player_id = ?"
  def revoke(connection: Connection, owner: PlayerId): IO[Unit] =
    Database.execute(connection, revokeSql, List(owner.value)).void
