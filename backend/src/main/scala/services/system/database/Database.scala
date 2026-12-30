package services.system.database

import cats.effect.{IO, Resource}
import cats.Monad
import cats.syntax.all.*
import java.sql.{Connection, DriverManager, PreparedStatement, ResultSet}
import java.util.UUID

/** JDBC infrastructure only. Domain statements and row mappings live in their own Table modules. */
object Database:
  type Parameter = UUID | String | Int | Long | Boolean

  private def open: Resource[IO, Connection] =
    Resource.fromAutoCloseable(IO.blocking {
      DriverManager.getConnection(
        sys.env("DATABASE_URL"), sys.env("PGUSER"), sys.env.getOrElse("PGPASSWORD", "")
      )
    })

  def transaction[A](business: Connection => IO[A]): IO[A] =
    open.use { connection =>
      val rollback = IO.blocking(connection.rollback())
      IO.uncancelable { poll =>
        IO.blocking(connection.setAutoCommit(false)) *>
          poll(IO.defer(business(connection))).onCancel(rollback)
            .flatTap(_ => IO.blocking(connection.commit()))
            .onError(_ => rollback)
      }
    }

  private def bind(
    connection: Connection, sql: String, parameters: List[Parameter]
  ): Resource[IO, PreparedStatement] =
    Resource.fromAutoCloseable(IO.blocking(connection.prepareStatement(sql)))
      .evalTap(statement => parameters.zipWithIndex.traverse_ { (arg, i) =>
        IO.blocking(statement.setObject(i + 1, arg))
      })

  def execute(
    connection: Connection, sql: String, parameters: List[Parameter] = Nil
  ): IO[Int] =
    bind(connection, sql, parameters).use(statement => IO.blocking(statement.executeUpdate()))

  def query[A](connection: Connection, sql: String, parameters: List[Parameter])(
    read: ResultSet => A
  ): IO[List[A]] =
    bind(connection, sql, parameters).use { statement =>
      Resource.fromAutoCloseable(IO.blocking(statement.executeQuery())).use { rows =>
        Monad[IO].tailRecM(List.empty[A]) { reversed =>
          IO.blocking {
            if rows.next() then Left(read(rows) :: reversed)
            else Right(reversed.reverse)
          }
        }
      }
    }
