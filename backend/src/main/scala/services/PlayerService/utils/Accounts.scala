package services.PlayerService.utils

import cats.effect.IO
import java.security.{MessageDigest, SecureRandom}
import java.sql.Connection
import java.util.{HexFormat, Locale, UUID}
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec
import services.PlayerService.objects.*
import services.PlayerService.objects.apiTypes.AccountSession
import services.PlayerService.tables.AccountTable.AccountTable
import services.PlayerService.tables.GameSaveTable.GameSaveTable
import services.PlayerService.tables.PlayerSessionTable.PlayerSessionTable
import services.system.objects.{ApiError, ErrorCode}

private[PlayerService] object Accounts:
  private[PlayerService] val admin = AccountName("zzzaurak")
  private val rounds = 600000
  private val hex = HexFormat.of()

  private[PlayerService] def normalize(raw: String): Either[ApiError, AccountName] =
    val name = raw.trim.toLowerCase(Locale.ROOT)
    Either.cond(name.matches("[a-z0-9_]{3,24}"), AccountName(name),
      ApiError(ErrorCode.BadInput, "账号需为 3 至 24 位英文字母、数字或下划线。"))

  private[PlayerService] def validPassword(password: String): Either[ApiError, Unit] =
    Either.cond(password.length >= 8 && password.length <= 128 && !password.isBlank, (),
      ApiError(ErrorCode.BadInput, "密码需要 8 至 128 个字符，不能全为空格。"))

  private[PlayerService] def replacement(current: String, next: String): Either[ApiError, Unit] =
    validPassword(next).flatMap(_ => Either.cond(current != next, (),
      ApiError(ErrorCode.BadInput, "新密码不能与当前密码相同。")))

  private def derive(password: String, salt: String, iterations: Int): IO[Array[Byte]] =
    IO.blocking(new PBEKeySpec(password.toCharArray, hex.parseHex(salt), iterations, 256)).bracket { spec =>
      IO.blocking(SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded)
    }(spec => IO.delay(spec.clearPassword()))

  private[PlayerService] def hash(password: String): IO[PasswordHash] =
    for
      salt <- IO.blocking(hex.formatHex(new SecureRandom().generateSeed(16)))
      bytes <- derive(password, salt, rounds)
    yield PasswordHash(salt, rounds, hex.formatHex(bytes))

  private[PlayerService] def verify(password: String, record: Option[LoginRecord]): IO[PlayerId] =
    val stored = record.map(_.password).getOrElse(PasswordHash("00" * 16, rounds, "00" * 32))
    derive(password, stored.salt, stored.iterations).flatMap { candidate =>
      val matches = MessageDigest.isEqual(candidate, hex.parseHex(stored.digest))
      IO.fromOption(record.filter(_ => matches).map(_.playerId))(
        ApiError(ErrorCode.AuthRequired, "账号或密码不正确。", 401))
    }

  private[PlayerService] def requireGuest(connection: Connection, owner: PlayerId): IO[Unit] =
    AccountTable.find(connection, owner).flatMap(profile => IO.raiseWhen(profile.nonEmpty)(
      ApiError(ErrorCode.InvalidState, "请先退出当前账号。", 409)))

  /** Preserve slot numbers where possible. A revision-zero guest slot has no saved progress. */
  private[PlayerService] def transfers(source: List[GameSave], target: List[GameSave]):
      Either[ApiError, List[(SaveId, SlotNumber)]] =
    val free = (1 to 3).toList.map(SlotNumber(_)).diff(target.map(_.slot))
    val (same, collisions) = source.filter(_.revision.value > 0).partition(save => free.contains(save.slot))
    val available = free.diff(same.map(_.slot))
    Either.cond(collisions.size <= available.size,
      same.map(save => save.saveId -> save.slot) ++ collisions.map(_.saveId).zip(available),
      ApiError(ErrorCode.SlotsFull, "账号空位不足。可先保留游客存档，单独登录。", 409))

  private[PlayerService] def issue(connection: Connection, owner: PlayerId): IO[AccountSession] =
    for
      token <- IO.blocking(SessionToken(UUID.randomUUID().toString + UUID.randomUUID().toString))
      _ <- PlayerSessionTable.insert(connection, owner, token)
      account <- AccountTable.find(connection, owner)
      profile <- IO.fromOption(account)(IllegalStateException("Missing account"))
      slots <- GameSaveTable.list(connection, owner)
    yield AccountSession(token, profile, slots)
