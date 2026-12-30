package services.system.routes

import cats.effect.IO
import io.circe.{Decoder, Encoder, Json}
import io.circe.syntax.*
import java.sql.Connection
import java.util.Locale
import scala.compiletime.constValue
import scala.deriving.Mirror
import services.PlayerService.objects.PlayerId
import services.system.api.{APIMessage, NoRequestMessage}
import services.system.objects.{ApiError, ErrorCode}

/** Registration holds a function, never an instance of a request from a previous call. */
final case class Endpoint(
  service: String,
  action: String,
  authenticated: Boolean,
  run: (Json, Connection, Option[PlayerId]) => IO[Json]
)

object Endpoint:
  inline def actionOf[M](using mirror: Mirror.Of[M]): String =
    constValue[mirror.MirroredLabel].toString.stripSuffix("Message").toLowerCase(Locale.ROOT)

  inline def noRequest[M <: NoRequestMessage[A], A: Encoder](
    service: String, create: () => M
  )(using Mirror.Of[M]): Endpoint =
    Endpoint(service, actionOf[M], false, (_, connection, _) => create().plan(connection).map(_.asJson))

  inline def register[M <: APIMessage[A], A: Encoder](service: String)(
    using decoder: Decoder[M], mirror: Mirror.Of[M]
  ): Endpoint =
    Endpoint(service, actionOf[M], true, (json, connection, player) =>
      for
        id <- IO.fromOption(player)(ApiError(ErrorCode.AuthRequired, "请先登录。", 401))
        fields <- IO.fromOption(json.asObject)(ApiError(ErrorCode.BadInput, "请提交对象。"))
        trusted = Json.fromJsonObject(fields.add("playerId", id.asJson))
        message <- IO.fromEither(decoder.decodeJson(trusted).left.map(_ =>
          ApiError(ErrorCode.BadInput, "请求的类型或字段不匹配。")))
        response <- message.plan(connection)
      yield response.asJson
    )
