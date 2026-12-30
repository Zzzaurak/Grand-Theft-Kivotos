package services.PlayerService.tables.AccountTable

import cats.effect.IO
import cats.syntax.all.*
import java.sql.{Connection, ResultSet}
import java.util.UUID
import services.PlayerService.objects.*
import services.PlayerService.objects.apiTypes.AccountProfile
import services.system.database.Database

object AccountTable:
  private def profile(row: ResultSet): Either[IllegalStateException, AccountProfile] =
    AccountRole.fromString(row.getString("role")).left.map(IllegalStateException(_)).map { role =>
      AccountProfile(Some(AccountName(row.getString("username"))), role,
        row.getBoolean("invulnerable"), row.getBoolean("one_shot"))
    }

  private val insertSql =
    """INSERT INTO accounts(player_id, username, salt, iterations, digest, role)
      |VALUES (?, ?, ?, ?, ?, ?) ON CONFLICT DO NOTHING""".stripMargin
  def insert(connection: Connection, owner: PlayerId, name: AccountName, password: PasswordHash,
             role: AccountRole): IO[Boolean] =
    Database.execute(connection, insertSql, List(owner.value, name.value, password.salt, password.iterations,
      password.digest, AccountRole.toString(role))).map(_ == 1)

  private val credentialsSql = "SELECT player_id, salt, iterations, digest FROM accounts WHERE username = ?"
  def credentials(connection: Connection, name: AccountName): IO[Option[LoginRecord]] =
    Database.query(connection, credentialsSql, List(name.value)) { row =>
      LoginRecord(PlayerId(row.getObject("player_id", classOf[UUID])),
        PasswordHash(row.getString("salt"), row.getInt("iterations"), row.getString("digest")))
    }.map(_.headOption)

  private val changePasswordSql =
    """UPDATE accounts SET salt = ?, iterations = ?, digest = ?
      |WHERE player_id = ? AND digest = ?""".stripMargin
  def changePassword(connection: Connection, owner: PlayerId, previous: PasswordHash, next: PasswordHash): IO[Boolean] =
    Database.execute(connection, changePasswordSql,
      List(next.salt, next.iterations, next.digest, owner.value, previous.digest)).map(_ == 1)

  private val findSql = "SELECT username, role, invulnerable, one_shot FROM accounts WHERE player_id = ?"
  def find(connection: Connection, owner: PlayerId): IO[Option[AccountProfile]] =
    Database.query(connection, findSql, List(owner.value))(profile).flatMap(rows => IO.fromEither(rows.headOption.sequence))

  private val setAssistsSql =
    """UPDATE accounts SET invulnerable = ?, one_shot = ? WHERE player_id = ? AND role = 'admin'
      |RETURNING username, role, invulnerable, one_shot""".stripMargin
  def setAssists(connection: Connection, owner: PlayerId, invulnerable: Boolean, oneShot: Boolean): IO[Option[AccountProfile]] =
    Database.query(connection, setAssistsSql, List(invulnerable, oneShot, owner.value))(profile).flatMap(rows => IO.fromEither(rows.headOption.sequence))
