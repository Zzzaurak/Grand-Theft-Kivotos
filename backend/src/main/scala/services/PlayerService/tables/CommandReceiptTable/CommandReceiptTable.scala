package services.PlayerService.tables.CommandReceiptTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database
import cats.syntax.all.*
import io.circe.parser.parse
import services.PlayerService.objects.{SaveId, CommandId, SavedCommand}

object CommandReceiptTable:
  private val findSql = "SELECT request, reply FROM command_receipts WHERE save_id = ? AND command_id = ?"
  def find(connection: Connection, save: SaveId, id: CommandId): IO[Option[SavedCommand]] =
    Database.query(connection, findSql, List(save.value, id.value)) { row =>
      for
        request <- parse(row.getString("request"))
        reply <- parse(row.getString("reply"))
      yield SavedCommand(request, reply)
    }.flatMap(rows => IO.fromEither(rows.headOption.sequence))

  private val recordSql =
    "INSERT INTO command_receipts (save_id, command_id, request, reply) VALUES (?, ?, ?::jsonb, ?::jsonb)"
  def record(connection: Connection, save: SaveId, id: CommandId, data: SavedCommand): IO[Unit] =
    Database.execute(connection, recordSql, List(save.value, id.value, data.request.noSpaces, data.reply.noSpaces)).void
