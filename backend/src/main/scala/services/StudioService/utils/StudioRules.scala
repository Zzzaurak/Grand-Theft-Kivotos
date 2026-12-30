package services.StudioService.utils

import services.StudioService.objects.*
import services.system.objects.{ApiError, ErrorCode}

/** The same quotes drive preview and purchase. No clock, mutable balance, or database here. */
private[StudioService] object StudioRules:
  private val zero = ResearchLevel(0)
  private val prices = Vector(Cash(120), Cash(280), Cash(480))
  private[StudioService] val initial =
    Studio(Cash(0), Clout(0), Development(zero, zero, zero, zero), Interior(Set.empty, Nil))

  private[StudioService] def unlocked(studio: Studio, store: List[DecorOffer]): Studio =
    val max = ResearchLevel(prices.size)
    studio.copy(development = Development(max, max, max, max),
      interior = studio.interior.copy(owned = store.map(_.item).toSet))

  private[StudioService] def garage(rows: List[GarageFinish], admin: Boolean): List[GarageFinish] =
    if !admin then rows
    else
      for
        vehicle <- GarageModel.values.toList
        style <- Livery.values.toList
        current = rows.find(row => row.vehicle == vehicle && row.fitted).map(_.livery).getOrElse(Livery.Stock)
      yield GarageFinish(vehicle, style, style == current)

  private def liveryPrice(livery: Livery): Cash = livery match
    case Livery.Stock    => Cash(0)
    case Livery.Sakura   => Cash(180)
    case Livery.Lagoon   => Cash(680)
    case Livery.Voltage  => Cash(1680)
    case Livery.Midnight => Cash(3200)

  private[StudioService] val liveries: List[LiveryOffer] =
    Livery.values.toList.map(style => LiveryOffer(style, liveryPrice(style)))

  private[StudioService] def fit(
    studio: Studio, garage: List[GarageFinish], vehicle: GarageModel, livery: Livery, purchase: Boolean
  ): Either[ApiError, StudioUpdate] =
    val owned = garage.exists(row => row.vehicle == vehicle && row.livery == livery)
    val cost = if owned then Cash(0) else liveryPrice(livery)
    if cost.value > 0 && !purchase then
      Left(ApiError(ErrorCode.NotOwned, "这款涂装尚未解锁，请先确认购买。"))
    else debit(studio, cost, LedgerReason.Livery)

  private[StudioService] def quote(levels: Development, track: ResearchTrack): Offer =
    val current = track match
      case ResearchTrack.Story => levels.story
      case ResearchTrack.Art   => levels.art
      case ResearchTrack.Code  => levels.code
      case ResearchTrack.Test  => levels.test
    Offer(track, current, prices.lift(current.value))

  private[StudioService] def debit(studio: Studio, amount: Cash, reason: LedgerReason): Either[ApiError, StudioUpdate] =
    if amount.value < 0 || studio.cash.value < amount.value then
      Left(ApiError(ErrorCode.NoFunds, "经费不足，先去白板挑个委托吧。"))
    else
      val balance = Cash(studio.cash.value - amount.value)
      Right(StudioUpdate(studio.copy(cash = balance),
        LedgerEntry(reason, CashChange(-amount.value), Clout(0), balance)))

  private[StudioService] def invest(studio: Studio, track: ResearchTrack): Either[ApiError, StudioUpdate] =
    val old = studio.development
    val offer = quote(old, track)
    val next = ResearchLevel(offer.current.value + 1)
    val upgraded = track match
      case ResearchTrack.Story => old.copy(story = next)
      case ResearchTrack.Art   => old.copy(art = next)
      case ResearchTrack.Code  => old.copy(code = next)
      case ResearchTrack.Test  => old.copy(test = next)
    for
      cost <- offer.price.toRight(ApiError(ErrorCode.AtLimit, "这个方向已经满级啦。"))
      result <- debit(studio.copy(development = upgraded), cost, LedgerReason.Research)
    yield result

  private[StudioService] def decorate(
    studio: Studio, item: Option[DecorId], slot: DisplaySlot, store: List[DecorOffer]
  ): Either[ApiError, StudioUpdate] =
    val old = studio.interior
    val remaining = old.displayed.filterNot(p => p.slot == slot || item.contains(p.item))
    item match
      case None =>
        val layout = old.copy(displayed = remaining)
        debit(studio.copy(interior = layout), Cash(0), LedgerReason.Decor)
      case Some(id) =>
        for
          offer <- store.find(_.item == id).toRight(ApiError(ErrorCode.BadInput, "店里没有这件家具。"))
          cost = if old.owned.contains(id) then Cash(0) else offer.price
          layout = Interior(old.owned + id, DisplayItem(id, slot) :: remaining)
          result <- debit(studio.copy(interior = layout), cost, LedgerReason.Decor)
        yield result

  private[StudioService] def credit(studio: Studio, grant: Grant, reason: LedgerReason): Either[ApiError, StudioUpdate] =
    val cash = BigInt(studio.cash.value) + grant.cash.value
    val clout = BigInt(studio.clout.value) + grant.clout.value
    if grant.cash.value < 0 || grant.clout.value < 0 || !cash.isValidLong || !clout.isValidLong then
      Left(ApiError(ErrorCode.InvalidState, "这笔奖励超出了允许范围。"))
    else
      val next = studio.copy(cash = Cash(cash.longValue), clout = Clout(clout.longValue))
      Right(StudioUpdate(next, LedgerEntry(reason, CashChange(grant.cash.value), grant.clout, next.cash)))
