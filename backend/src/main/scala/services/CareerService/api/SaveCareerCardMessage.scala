package services.CareerService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.CareerService.objects.CareerCard
import services.CareerService.tables.CareerCardTable.CareerCardTable
import services.CareerService.utils.CareerRules
import services.PlayerService.api.GetAccountMessage
import services.PlayerService.objects.{AccountRole, PlayerId}
import services.system.api.APIMessage
import services.system.objects.{ApiError, ErrorCode}

/** Persist a registered account's chosen avatar and optional title. Derive
  * eligibility from game records in this transaction, never from the client.
  */
final case class SaveCareerCardMessage(playerId: PlayerId, card: CareerCard) extends APIMessage[CareerCard]:
  override def plan(connection: Connection): IO[CareerCard] =
    for
      account <- GetAccountMessage(playerId).plan(connection)
      _ <- IO.raiseWhen(account.role == AccountRole.Guest)(ApiError(ErrorCode.Forbidden, "注册账号后可以保存名片。", 403))
      report <- GetCareerMessage(playerId).plan(connection)
      allowed <- IO.fromEither(CareerRules.authorize(card, report.achievements))
      _ <- CareerCardTable.save(connection, playerId, allowed)
    yield allowed

object SaveCareerCardMessage:
  given Encoder[SaveCareerCardMessage] = deriveEncoder
  given Decoder[SaveCareerCardMessage] = deriveDecoder
