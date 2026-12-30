package services.PlayerService

import java.util.UUID
import munit.CatsEffectSuite
import services.PlayerService.objects.*
import services.PlayerService.utils.Accounts
import services.system.objects.ErrorCode

final class AccountSuite extends CatsEffectSuite:
  private def save(slot: Int, revision: Long = 1): GameSave =
    GameSave(SaveId(new UUID(0, slot.toLong)), SlotNumber(slot), SaveRevision(revision))

  test("names are normalized before reserving the administrator and passwords are not trimmed") {
    assertEquals(Accounts.normalize(" ZzzAURAK "), Right(Accounts.admin))
    assert(Accounts.normalize("a b").isLeft)
    assert(Accounts.normalize("xy").isLeft)
    assert(Accounts.validPassword("        ").isLeft)
    assert(Accounts.validPassword("a" * 129).isLeft)
    assert(Accounts.validPassword(" A b 123").isRight)
  }

  test("replacement must be different and satisfy the registration policy") {
    val old = "guest-only"
    assert(Accounts.replacement(old, old).isLeft)
    assert(Accounts.replacement(old, "short").isLeft)
    assert(Accounts.replacement(old, "        ").isLeft)
    assert(Accounts.replacement(old, "x" * 129).isLeft)
    assert(Accounts.replacement(old, old + " ").isRight)
    assert(Accounts.replacement(old, "新密码安全测试一").isRight)
  }

  test("salts differ and only the right password authenticates") {
    val player = PlayerId(new UUID(1, 2))
    val password = "测试专用 1234"
    for
      first <- Accounts.hash(password)
      other <- Accounts.hash(password)
      record = Some(LoginRecord(player, first))
      right <- Accounts.verify(password, record)
      wrong <- Accounts.verify(password.trim + " ", record).attempt
      missing <- Accounts.verify(password, None).attempt
    yield
      assertNotEquals(first.salt, other.salt)
      assertNotEquals(first.digest, other.digest)
      assertEquals(right, player)
      assert(wrong.isLeft && missing.isLeft)
  }

  test("import reserves free original slots before resolving collisions; full imports fail as a unit") {
    val guest = List(save(1), save(2), save(3, 0))
    val moved = Accounts.transfers(guest, List(save(1)))
    assertEquals(moved, Right(List(save(2).saveId -> SlotNumber(2), save(1).saveId -> SlotNumber(3))))
    assertEquals(Accounts.transfers(guest, List(save(1), save(3))).left.map(_.code), Left(ErrorCode.SlotsFull))
    assertEquals(Accounts.transfers(List(save(3, 0)), List(save(1), save(2), save(3))), Right(Nil))
  }
