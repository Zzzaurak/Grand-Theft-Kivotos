package services.StudioService.tables.LedgerEntryTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database
import cats.syntax.all.*
import services.PlayerService.objects.{CommandId, SaveId}
import services.StudioService.objects.*

object LedgerEntryTable:
  private val appendSql =
    """INSERT INTO ledger_entries (save_id, command_id, reason, cash_change, earned, balance)
      |VALUES (?, ?, ?, ?, ?, ?)""".stripMargin
  def append(connection: Connection, save: SaveId, commandId: CommandId, entry: LedgerEntry): IO[Unit] =
    Database.execute(connection, appendSql, List(save.value, commandId.value,
      LedgerReason.toString(entry.reason), entry.change.value, entry.earned.value, entry.balance.value)).void

  private val recentSql =
    """SELECT reason, cash_change, earned, balance FROM ledger_entries
      |WHERE save_id = ? ORDER BY entry_id DESC LIMIT 10""".stripMargin
  def recent(connection: Connection, save: SaveId): IO[List[LedgerEntry]] =
    Database.query(connection, recentSql, List(save.value)) { row =>
      LedgerReason.fromString(row.getString("reason")).map(reason =>
        LedgerEntry(reason, CashChange(row.getLong("cash_change")), Clout(row.getLong("earned")),
          Cash(row.getLong("balance"))))
    }.flatMap(values => IO.fromEither(values.sequence.leftMap(msg => IllegalStateException(msg))))

  private val totalsSql =
    """SELECT reason, sum(cash_change) AS net, sum(earned) AS clout
      |FROM ledger_entries WHERE save_id = ? GROUP BY reason""".stripMargin
  def totals(connection: Connection, save: SaveId): IO[List[LedgerTotal]] =
    Database.query(connection, totalsSql, List(save.value)) { row =>
      LedgerReason.fromString(row.getString("reason")).map(reason =>
        LedgerTotal(reason, CashChange(row.getLong("net")), Clout(row.getLong("clout"))))
    }.flatMap(rows => IO.fromEither(rows.sequence.leftMap(IllegalStateException(_))))
