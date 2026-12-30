package services.CareerService.routes

import services.CareerService.api.{GetCareerMessage, SaveCareerCardMessage}
import services.CareerService.objects.CareerCard
import services.CareerService.objects.apiTypes.CareerResponse
import services.system.routes.Endpoint

object CareerRoutes:
  private val service = "CareerService"
  val apiMessages = List(
    Endpoint.register[GetCareerMessage, CareerResponse](service),
    Endpoint.register[SaveCareerCardMessage, CareerCard](service)
  )
