package services.PlayerService.api

import cats.effect.IO
import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}
import java.sql.Connection
import services.PlayerService.objects.*
import services.PlayerService.tables.AccountTable.AccountTable
import services.system.api.APIMessage
import java.nio.file.{Files, Path, StandardOpenOption}
import java.nio.file.attribute.PosixFilePermissions
import java.util.UUID
import services.PlayerService.tables.PlayerTable.PlayerTable
import services.PlayerService.utils.Accounts

/** Internal startup only. A preexisting account is never promoted or reset by changing the file. */
final case class InitializeAdminMessage(passwordFile: String) extends APIMessage[Unit]:
  override def plan(connection: Connection): IO[Unit] =
    AccountTable.credentials(connection, Accounts.admin).flatMap { found =>
      IO.whenA(found.isEmpty) {
        for
          password <- IO.blocking {
            val path = Path.of(passwordFile)
            if Files.notExists(path) then
              val permissions = PosixFilePermissions.asFileAttribute(PosixFilePermissions.fromString("rw-------"))
              if path.getFileSystem.supportedFileAttributeViews().contains("posix") then Files.createFile(path, permissions)
              else Files.createFile(path)
              Files.writeString(path, UUID.randomUUID().toString.replace("-", "") + "\n", StandardOpenOption.WRITE)
            Files.readString(path).stripTrailing()
          }
          _ <- IO.fromEither(Accounts.validPassword(password))
          hash <- Accounts.hash(password)
          owner <- IO.blocking(PlayerId(UUID.randomUUID()))
          _ <- PlayerTable.insert(connection, owner)
          created <- AccountTable.insert(connection, owner, Accounts.admin, hash, AccountRole.Admin)
          _ <- IO.raiseUnless(created)(IllegalStateException("Administrator initialization conflict"))
        yield ()
      }
    }

object InitializeAdminMessage:
  given Encoder[InitializeAdminMessage] = deriveEncoder
  given Decoder[InitializeAdminMessage] = deriveDecoder
