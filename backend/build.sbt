ThisBuild / scalaVersion := "3.3.5"
ThisBuild / version := "1.0.0"
name := "kivotos-arcade"
scalacOptions ++= Seq("-deprecation", "-unchecked", "-feature", "-Wunused:imports")
libraryDependencies ++= Seq(
  "org.typelevel" %% "cats-effect" % "3.6.3",
  "org.http4s" %% "http4s-ember-server" % "0.23.30",
  "org.http4s" %% "http4s-dsl" % "0.23.30",
  "org.http4s" %% "http4s-circe" % "0.23.30",
  "io.circe" %% "circe-generic" % "0.14.10",
  "io.circe" %% "circe-parser" % "0.14.10",
  "org.postgresql" % "postgresql" % "42.7.5",
  "org.slf4j" % "slf4j-simple" % "2.0.16",
  "org.scalameta" %% "munit" % "1.0.3" % Test,
  "org.typelevel" %% "munit-cats-effect" % "2.0.0" % Test
)
Compile / unmanagedResourceDirectories += baseDirectory.value.getParentFile / "content"
Compile / run / fork := true
Compile / run / mainClass := Some("services.system.Main")
Compile / run / outputStrategy := Some(StdoutOutput)

lazy val stageRuntime = taskKey[Unit]("Stage the game server for local play")
stageRuntime := {
  val output = baseDirectory.value.getParentFile / "dist" / "server"
  IO.createDirectory(output)
  val jars = (Runtime / dependencyClasspath).value.map(_.data).filter(_.isFile)
  val app = (Compile / packageBin).value
  jars.foreach(jar => IO.copyFile(jar, output / jar.getName, preserveLastModified = true))
  IO.copyFile(app, output / "game.jar")
}
