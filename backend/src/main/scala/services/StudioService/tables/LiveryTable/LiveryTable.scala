package services.StudioService.tables.LiveryTable

import cats.effect.IO
import cats.syntax.all.*
import java.sql.Connection
import services.PlayerService.objects.SaveId
import services.StudioService.objects.{GarageFinish, GarageModel, Livery}
import services.system.database.Database

object LiveryTable:
  private val listSql =
    """SELECT vehicle, livery, fitted FROM garage_liveries
      |WHERE save_id = ? ORDER BY vehicle, livery""".stripMargin
  def list(connection: Connection, save: SaveId): IO[List[GarageFinish]] =
    Database.query(connection, listSql, List(save.value)) { row =>
      for
        vehicle <- GarageModel.fromString(row.getString("vehicle"))
        livery <- Livery.fromString(row.getString("livery"))
      yield GarageFinish(vehicle, livery, row.getBoolean("fitted"))
    }.flatMap(rows => IO.fromEither(rows.sequence.leftMap(msg => IllegalStateException(msg))))

  private val unfitSql =
    "UPDATE garage_liveries SET fitted = FALSE WHERE save_id = ? AND vehicle = ? AND fitted"
  private def unfit(connection: Connection, save: SaveId, vehicle: GarageModel): IO[Unit] =
    Database.execute(connection, unfitSql, List(save.value, GarageModel.toString(vehicle))).void

  private val fitSql =
    """INSERT INTO garage_liveries (save_id, vehicle, livery, fitted) VALUES (?, ?, ?, TRUE)
      |ON CONFLICT (save_id, vehicle, livery) DO UPDATE SET fitted = TRUE""".stripMargin
  def fit(connection: Connection, save: SaveId, vehicle: GarageModel, livery: Livery): IO[Unit] =
    unfit(connection, save, vehicle) *>
      Database.execute(connection, fitSql, List(save.value, GarageModel.toString(vehicle), Livery.toString(livery))).void
