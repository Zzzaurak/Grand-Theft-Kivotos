package services.MissionService.routes

import services.MissionService.api.*
import services.MissionService.objects.apiTypes.*
import services.system.routes.Endpoint

object MissionRoutes:
  private val service = "MissionService"
  val apiMessages = List(
    Endpoint.register[GetBoardMessage, BoardResponse](service),
    Endpoint.register[StartRunMessage, StartRunResponse](service),
    Endpoint.register[AbandonRunMessage, AbandonRunResponse](service),
    Endpoint.register[FinishRunMessage, FinishRunResponse](service),
    Endpoint.register[CollectTapeMessage, CollectTapeResponse](service)
  )
