package services.StudioService.tables.LedgerEntryTable

import cats.effect.IO
import java.sql.Connection
import services.system.database.Database

object LedgerEntryTableInitializer:
  private val initializeSql =
    """CREATE TABLE IF NOT EXISTS ledger_entries (
      |  entry_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
      |  save_id UUID NOT NULL REFERENCES game_saves(save_id) ON DELETE CASCADE,
      |  command_id UUID NOT NULL,
      |  reason TEXT NOT NULL CONSTRAINT ledger_reason_supported
      |    CHECK (reason IN ('firstclear','replay','tape','research','decor','livery')),
      |  cash_change BIGINT NOT NULL,
      |  earned BIGINT NOT NULL CHECK (earned >= 0),
      |  balance BIGINT NOT NULL CHECK (balance >= 0),
      |  UNIQUE (save_id, command_id)
      |);
      |DO $upgrade$
      |BEGIN
      |  IF EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'ledger_entries'::regclass
      |             AND conname = 'ledger_entries_reason_check') THEN
      |    ALTER TABLE ledger_entries DROP CONSTRAINT ledger_entries_reason_check,
      |      ADD CONSTRAINT ledger_reason_supported
      |      CHECK (reason IN ('firstclear','replay','tape','research','decor','livery'));
      |  END IF;
      |END $upgrade$;
      |CREATE INDEX IF NOT EXISTS ledger_history ON ledger_entries (save_id,entry_id DESC)""".stripMargin

  def initialize(connection: Connection): IO[Unit] =
    Database.execute(connection, initializeSql).void
