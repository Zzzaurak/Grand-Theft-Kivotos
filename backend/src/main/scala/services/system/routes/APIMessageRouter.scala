package services.system.routes

import cats.effect.IO
import io.circe.Json
import io.circe.syntax.*
import org.http4s.{HttpRoutes, Request, Response, Status}
import org.http4s.dsl.io.*
import org.http4s.circe.*
import services.PlayerService.api.ResolveSessionMessage
import services.PlayerService.objects.SessionToken
import services.system.database.Database
import services.system.objects.{ApiError, ErrorCode}

object APIMessageRouter:
  private def token(request: Request[IO]): IO[SessionToken] =
    val bearer = request.headers.headers.collectFirst {
      case header if header.name.toString.equalsIgnoreCase("Authorization") && header.value.startsWith("Bearer ") =>
        SessionToken(header.value.stripPrefix("Bearer "))
    }
    IO.fromOption(bearer)(ApiError(ErrorCode.AuthRequired, "需要玩家证。", 401))

  private def failure(error: Throwable): IO[Response[IO]] = error match
    case api: ApiError =>
      val status = Status.fromInt(api.status).getOrElse(Status.BadRequest)
      IO.pure(Response[IO](status).withEntity(Json.obj("code" -> api.code.asJson, "message" -> api.detail.asJson)))
    case other =>
      IO.println("Arcade request failed: " + other.getClass.getName) *>
        InternalServerError(Json.obj("code" -> ErrorCode.ServerError.asJson,
          "message" -> "没有完成写入，请保留当前进度重试。".asJson))

  def routes(endpoints: List[Endpoint]): HttpRoutes[IO] =
    val registered = endpoints.map(endpoint => (endpoint.service, endpoint.action) -> endpoint).toMap
    HttpRoutes.of[IO] {
      case GET -> Root / "health" => Ok(Json.obj("service" -> "KivotosArcade".asJson))
      case request @ POST -> Root / "api" / service / action =>
        val result = for
          endpoint <- IO.fromOption(registered.get((service, action)))(
            ApiError(ErrorCode.NotFound, "没有这个接口。", 404))
          body <- request.as[Json].handleErrorWith(_ => IO.raiseError(ApiError(ErrorCode.BadJson, "JSON 格式错误。")))
          json <- Database.transaction { connection =>
            val player = if endpoint.authenticated then
              token(request).flatMap(value => ResolveSessionMessage(value).plan(connection)).map(Some(_))
            else IO.pure(None)
            player.flatMap(id => endpoint.run(body, connection, id))
          }
          reply <- Ok(json)
        yield reply
        result.handleErrorWith(failure)
    }
