package services.PlayerService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.PlayerService.objects.PlayerId
import services.PlayerService.objects.apiTypes.AccountSession
import services.PlayerService.tables.AccountTable.AccountTable
import services.PlayerService.tables.PlayerSessionTable.PlayerSessionTable
import services.PlayerService.utils.Accounts
import services.system.api.APIMessage
import services.system.objects.{ApiError, ErrorCode}

/** Check the authenticated owner's current password, replace its verifier and
  * rotate the session in one transaction. No credential enters a save receipt.
  */
final case class ChangePasswordMessage(
  playerId: PlayerId, currentPassword: String, newPassword: String
) extends APIMessage[AccountSession]:
  override def plan(connection: Connection): IO[AccountSession] =
    val incorrect = ApiError(ErrorCode.BadInput, "当前密码不正确。")
    for
      profile <- AccountTable.find(connection, playerId)
      name <- IO.fromOption(profile.flatMap(_.name))(ApiError(ErrorCode.Forbidden, "请先绑定账号。", 403))
      _ <- IO.raiseUnless(Accounts.validPassword(currentPassword).isRight)(incorrect)
      stored <- AccountTable.credentials(connection, name)
      login <- IO.fromOption(stored.filter(_.playerId == playerId))(incorrect)
      _ <- Accounts.verify(currentPassword, Some(login)).adaptError { case _: ApiError => incorrect }
      _ <- IO.fromEither(Accounts.replacement(currentPassword, newPassword))
      next <- Accounts.hash(newPassword)
      changed <- AccountTable.changePassword(connection, playerId, login.password, next)
      _ <- IO.raiseUnless(changed)(ApiError(ErrorCode.AuthRequired, "账号已更新，请重新登录。", 401))
      _ <- PlayerSessionTable.revoke(connection, playerId)
      session <- Accounts.issue(connection, playerId)
    yield session

  override def toString: String = "ChangePasswordMessage(<redacted>)"

object ChangePasswordMessage:
  given Encoder[ChangePasswordMessage] = deriveEncoder
  given Decoder[ChangePasswordMessage] = deriveDecoder
