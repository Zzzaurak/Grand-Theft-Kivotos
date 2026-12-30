package services.PlayerService.routes

import services.PlayerService.api.*
import services.PlayerService.objects.apiTypes.*
import services.PlayerService.objects.GameSave
import services.system.routes.Endpoint

object PlayerRoutes:
  private val service = "PlayerService"
  val apiMessages = List(
    Endpoint.noRequest[CreateGuestMessage, CreateGuestResponse](service, () => CreateGuestMessage()),
    Endpoint.register[GetAccountMessage, AccountProfile](service),
    Endpoint.register[RegisterAccountMessage, AccountSession](service),
    Endpoint.register[LoginMessage, AccountSession](service),
    Endpoint.register[ChangePasswordMessage, AccountSession](service),
    Endpoint.register[LogoutMessage, Boolean](service),
    Endpoint.register[SetAssistsMessage, AccountProfile](service),
    Endpoint.register[ListSlotsMessage, List[GameSave]](service),
    Endpoint.register[OpenSlotMessage, GameSave](service)
  )
