package services.StudioService.routes

import services.StudioService.api.*
import services.StudioService.objects.apiTypes.*
import services.system.routes.Endpoint

object StudioRoutes:
  private val service = "StudioService"
  val apiMessages = List(
    Endpoint.register[GetStudioMessage, StudioResponse](service),
    Endpoint.register[InvestDevelopmentMessage, PurchaseResponse](service),
    Endpoint.register[DecorateMessage, PurchaseResponse](service),
    Endpoint.register[FitLiveryMessage, PurchaseResponse](service)
  )
