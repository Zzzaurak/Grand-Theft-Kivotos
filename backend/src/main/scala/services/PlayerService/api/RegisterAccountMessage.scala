package services.PlayerService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.PlayerService.objects.*
import services.PlayerService.tables.AccountTable.AccountTable
import services.system.api.APIMessage
import services.PlayerService.objects.apiTypes.AccountSession
import services.PlayerService.utils.Accounts
import services.PlayerService.tables.PlayerSessionTable.PlayerSessionTable
import services.system.objects.{ApiError, ErrorCode}

/** Bind the current guest in place, preserving all three slots and invalidating the guest token. */
final case class RegisterAccountMessage(playerId: PlayerId, username: String, password: String) extends APIMessage[AccountSession]:
  override def plan(connection: Connection): IO[AccountSession] =
    for
      _ <- Accounts.requireGuest(connection, playerId)
      name <- IO.fromEither(Accounts.normalize(username))
      _ <- IO.fromEither(Accounts.validPassword(password))
      taken = ApiError(ErrorCode.Owned, "这个账号已被使用。", 409)
      _ <- IO.raiseWhen(name == Accounts.admin)(taken)
      hash <- Accounts.hash(password)
      inserted <- AccountTable.insert(connection, playerId, name, hash, AccountRole.Player)
      _ <- IO.raiseUnless(inserted)(taken)
      _ <- PlayerSessionTable.revoke(connection, playerId)
      result <- Accounts.issue(connection, playerId)
    yield result

object RegisterAccountMessage:
  given Encoder[RegisterAccountMessage] = deriveEncoder
  given Decoder[RegisterAccountMessage] = deriveDecoder
