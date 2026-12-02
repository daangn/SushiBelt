import Foundation
import Testing

@testable import KarrotImpression

struct ImpressionFiringDecideUseCaseTests {

  private final class Clock {
    var now = Date(timeIntervalSince1970: 0)
  }

  private func makeEntry(
    id: String,
    cooltime: ImpressionCooltime? = nil,
    tracksExit: Bool = false,
  ) -> ImpressionEntry {
    ImpressionEntry(
      item: ImpressionItem(id: id, visibilityThreshold: 0, tracksExit: tracksExit, cooltime: cooltime),
      isVisible: true,
      onImpressionEnter: {},
      onImpressionExit: nil,
    )
  }

  private func firedIDs(
    _ entries: Set<ImpressionEntry>,
    lastSnapshot: Set<ImpressionEntry> = [],
    cache: any ImpressionCooltimeCache,
  ) -> Set<AnyHashable> {
    let decision = ImpressionFiringDecideUseCase().execute(
      currentlyVisible: entries,
      lastSnapshot: lastSnapshot,
      enteredEntries: [],
      cooltimeCache: cache,
    )
    return Set(decision.entriesToFire.map(\.item.id))
  }

  @Test
  func entryWithoutCooltimeAlwaysFiresOnReentry() {
    let cache = InMemoryImpressionCooltimeCacheImpl(dateProvider: { Date() })
    let entry = makeEntry(id: "a")

    #expect(firedIDs([entry], cache: cache) == ["a"])
    #expect(firedIDs([entry], cache: cache) == ["a"])
  }

  @Test
  func reentryWithinCooltimeIsSuppressedUntilExpiry() {
    let clock = Clock()
    let cache = InMemoryImpressionCooltimeCacheImpl(dateProvider: { clock.now })
    let entry = makeEntry(id: "a", cooltime: .init(key: "a", coolingTime: 30))

    #expect(firedIDs([entry], cache: cache) == ["a"])

    clock.now.addTimeInterval(29)
    #expect(firedIDs([entry], cache: cache).isEmpty)

    clock.now.addTimeInterval(1)
    #expect(firedIDs([entry], cache: cache) == ["a"])
  }

  @Test
  func suppressedEntryDoesNotExtendCooltime() {
    let clock = Clock()
    let cache = InMemoryImpressionCooltimeCacheImpl(dateProvider: { clock.now })
    let entry = makeEntry(id: "a", cooltime: .init(key: "a", coolingTime: 30))

    #expect(firedIDs([entry], cache: cache) == ["a"])
    clock.now.addTimeInterval(20)
    #expect(firedIDs([entry], cache: cache).isEmpty)
    clock.now.addTimeInterval(10)
    #expect(firedIDs([entry], cache: cache) == ["a"])
  }

  @Test
  func entriesSharingCooltimeKeyShareOneCooldown() {
    let cache = InMemoryImpressionCooltimeCacheImpl(dateProvider: { Date() })
    let first = makeEntry(id: "a", cooltime: .init(key: "shared", coolingTime: 30))
    let second = makeEntry(id: "b", cooltime: .init(key: "shared", coolingTime: 30))

    #expect(firedIDs([first], cache: cache) == ["a"])
    #expect(firedIDs([second], cache: cache).isEmpty)
  }

  @Test
  func stillVisibleEntryIsNotRecheckedAgainstCache() {
    let cache = ImpressionCooltimeCacheSpy()
    let entry = makeEntry(id: "a", cooltime: .init(key: "a", coolingTime: 30))

    #expect(firedIDs([entry], lastSnapshot: [entry], cache: cache).isEmpty)
    #expect(cache.checkedKeys.isEmpty)
  }

  @Test
  func cooldownSuppressedEntryDoesNotProduceExit() {
    let cache = InMemoryImpressionCooltimeCacheImpl(dateProvider: { Date() })
    let entry = makeEntry(id: "a", cooltime: .init(key: "a", coolingTime: 30), tracksExit: true)
    _ = cache.isInCooltime(for: "a", coolingTime: 30)

    let decision = ImpressionFiringDecideUseCase().execute(
      currentlyVisible: [entry],
      lastSnapshot: [],
      enteredEntries: [],
      cooltimeCache: cache,
    )

    #expect(decision.entriesToFire.isEmpty)
    #expect(decision.enteredEntries.isEmpty)
  }

  @MainActor
  @Test
  func uikitTrackerAndSwiftUIEntryShareInjectedCache() {
    let cache = InMemoryImpressionCooltimeCacheImpl(dateProvider: { Date() })
    let tracker = ImpressionEventTrackerBuilder().build(cooltimeCache: cache) as! ImpressionEventTracker
    var uikitFired: [String] = []
    tracker.subscribe { uikitFired.append($0.id) }

    let entry = makeEntry(id: "product-1", cooltime: .init(key: "product-1", coolingTime: 30))
    #expect(firedIDs([entry], cache: cache) == ["product-1"])

    let item = VisibleStateDetectorItem(
      id: "product-1",
      target: Target(),
      ratio: 0,
      cooltime: .init(key: "product-1", coolingTime: 30),
    )
    tracker.onDetect(visibleItem: item)

    #expect(uikitFired.isEmpty)
  }

  private struct Target: ImpressionDetectorTarget {
    let frameInWindow = CGRect(x: 0, y: 0, width: 10, height: 10)
  }
}

private final class ImpressionCooltimeCacheSpy: ImpressionCooltimeCache {
  private(set) var checkedKeys: [String] = []

  func isInCooltime(for key: String, coolingTime: TimeInterval) -> Bool {
    checkedKeys.append(key)
    return false
  }

  func clear() {}
}
