package services.MissionService.utils

import cats.effect.IO
import java.sql.Connection
import services.MissionService.objects.History
import services.MissionService.tables.FirstClearTable.FirstClearTable
import services.MissionService.tables.MissionRunTable.MissionRunTable
import services.MissionService.tables.TapeTable.TapeTable
import services.PlayerService.objects.SaveId

private[MissionService] object HistoryReader:
  private[MissionService] def read(connection: Connection, id: SaveId): IO[History] =
    for
      cleared <- FirstClearTable.list(connection, id)
      tapes <- TapeTable.list(connection, id)
      endings <- MissionRunTable.endings(connection, id)
    yield History(cleared, tapes, endings)
