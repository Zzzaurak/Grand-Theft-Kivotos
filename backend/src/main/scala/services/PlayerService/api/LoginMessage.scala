package services.PlayerService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.PlayerService.objects.*
import services.PlayerService.tables.AccountTable.AccountTable
import services.system.api.APIMessage
import services.system.objects.{ApiError, ErrorCode}
import cats.syntax.all.*
import services.PlayerService.objects.apiTypes.AccountSession
import services.PlayerService.tables.GameSaveTable.GameSaveTable
import services.PlayerService.tables.PlayerSessionTable.PlayerSessionTable
import services.PlayerService.tables.PlayerTable.PlayerTable
import services.PlayerService.utils.Accounts

/** Authenticate first, then migrate whole guest slots under lock or keep the guest separate. Replace the previous account session. */
final case class LoginMessage(playerId: PlayerId, username: String, password: String, importGuest: Boolean) extends APIMessage[AccountSession]:
  override def plan(connection: Connection): IO[AccountSession] =
    for
      _ <- Accounts.requireGuest(connection, playerId)
      name <- IO.fromEither(Accounts.normalize(username))
      _ <- IO.fromEither(Accounts.validPassword(password))
      record <- AccountTable.credentials(connection, name)
      owner <- Accounts.verify(password, record)
      _ <- PlayerTable.lock(connection, owner)
      _ <- PlayerSessionTable.revoke(connection, owner)
      // Revocation can wait for a concurrent password change on the old session.
      // Recheck the verified record before transferring saves or issuing a token.
      current <- AccountTable.credentials(connection, name)
      _ <- IO.raiseUnless(current == record)(ApiError(ErrorCode.AuthRequired, "账号或密码不正确。", 401))
      _ <- IO.whenA(importGuest) {
        for
          guest <- GameSaveTable.list(connection, playerId)
          existing <- GameSaveTable.list(connection, owner)
          moves <- IO.fromEither(Accounts.transfers(guest, existing))
          _ <- moves.traverse_((save, slot) => GameSaveTable.transfer(connection, playerId, owner, save, slot))
          _ <- PlayerSessionTable.revoke(connection, playerId)
        yield ()
      }
      result <- Accounts.issue(connection, owner)
    yield result

object LoginMessage:
  given Encoder[LoginMessage] = deriveEncoder
  given Decoder[LoginMessage] = deriveDecoder
