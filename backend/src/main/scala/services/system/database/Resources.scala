package services.system.database

import cats.effect.{IO, Resource}
import io.circe.Decoder
import io.circe.parser.decode
import scala.io.Source

/** Read a versioned packaged data file without leaking open streams into business logic. */
object Resources:
  def read[A: Decoder](path: String): IO[A] =
    Resource.fromAutoCloseable(IO.blocking(Source.fromResource(path)))
      .use(source => IO.blocking(source.mkString))
      .flatMap(text => IO.fromEither(decode[A](text)))
