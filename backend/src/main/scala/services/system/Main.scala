package services.system

import cats.effect.{IO, IOApp}
import cats.syntax.all.*
import com.comcast.ip4s.*
import org.http4s.ember.server.EmberServerBuilder
import services.CareerService.routes.CareerRoutes
import services.CareerService.tables.CareerCardTable.CareerCardTableInitializer
import services.MissionService.routes.MissionRoutes
import services.MissionService.objects.RuleBook
import services.PlayerService.routes.PlayerRoutes
import services.PlayerService.api.InitializeAdminMessage
import services.PlayerService.tables.AccountTable.AccountTableInitializer
import services.StudioService.objects.DecorOffer
import services.StudioService.routes.StudioRoutes
import services.PlayerService.tables.PlayerTable.PlayerTableInitializer
import services.PlayerService.tables.PlayerSessionTable.PlayerSessionTableInitializer
import services.PlayerService.tables.GameSaveTable.GameSaveTableInitializer
import services.PlayerService.tables.CommandReceiptTable.CommandReceiptTableInitializer
import services.StudioService.tables.StudioTable.StudioTableInitializer
import services.StudioService.tables.LedgerEntryTable.LedgerEntryTableInitializer
import services.StudioService.tables.LiveryTable.LiveryTableInitializer
import services.MissionService.tables.MissionRunTable.MissionRunTableInitializer
import services.MissionService.tables.FirstClearTable.FirstClearTableInitializer
import services.MissionService.tables.TapeTable.TapeTableInitializer
import services.system.database.{Database, Resources}
import services.system.routes.APIMessageRouter

object Main extends IOApp.Simple:
  private val endpoints = PlayerRoutes.apiMessages ++ MissionRoutes.apiMessages ++ StudioRoutes.apiMessages ++ CareerRoutes.apiMessages

  private val initialize = Database.transaction { connection =>
    List(
      PlayerTableInitializer.initialize(connection),
      AccountTableInitializer.initialize(connection),
      IO.delay(sys.env.get("KIVOTOS_ADMIN_FILE")).flatMap(_.traverse_(path => InitializeAdminMessage(path).plan(connection))),
      PlayerSessionTableInitializer.initialize(connection),
      GameSaveTableInitializer.initialize(connection),
      CommandReceiptTableInitializer.initialize(connection),
      StudioTableInitializer.initialize(connection),
      LedgerEntryTableInitializer.initialize(connection),
      LiveryTableInitializer.initialize(connection),
      MissionRunTableInitializer.initialize(connection),
      FirstClearTableInitializer.initialize(connection),
      TapeTableInitializer.initialize(connection),
      CareerCardTableInitializer.initialize(connection)
    ).sequence_
  }

  override def run: IO[Unit] =
    for
      portText <- IO.delay(sys.env.getOrElse("PORT", "8096"))
      port <- IO.fromOption(Port.fromString(portText))(IllegalArgumentException("Invalid PORT"))
      _ <- Resources.read[RuleBook]("contract.json")
      _ <- Resources.read[List[DecorOffer]]("decor.json")
      _ <- initialize
      _ <- EmberServerBuilder.default[IO].withHost(host"127.0.0.1").withPort(port)
        .withHttpApp(APIMessageRouter.routes(endpoints).orNotFound).build
        .use(_ => IO.println("Kivotos Arcade API ready on " + port.toString) *> IO.never)
    yield ()
