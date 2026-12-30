package services.system.objects

import io.circe.{Decoder, Encoder}
import io.circe.generic.semiauto.{deriveDecoder, deriveEncoder}

final case class ApiError(code: ErrorCode, detail: String, status: Int = 400) extends RuntimeException(detail)

object ApiError:
  given Encoder[ApiError] = deriveEncoder
  given Decoder[ApiError] = deriveDecoder
