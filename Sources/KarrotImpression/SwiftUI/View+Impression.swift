//
//  Created by Jaxtyn Song on 3/25/26.
//  Copyright © 2026 Danggeun Market Inc. All rights reserved.
//

import SwiftUI

// MARK: - View Extensions

extension View {

  /// Creates a container for descendant views registered with `.impressionTrackable()`.
  ///
  /// The container manages its visible bounds and tracking activity in response
  /// to view and app lifecycle events. It checks each new entry's
  /// ``ImpressionItem/cooltime`` against `cooltimeCache`.
  ///
  /// ```swift
  /// List {
  ///   ForEach(items, id: \.self) { item in
  ///     Text(item)
  ///       .impressionTrackable(
  ///         id: item,
  ///         cooltime: ImpressionCooltime(key: item, coolingTime: 30)
  ///       ) {
  ///         print("Impression: \(item)")
  ///       }
  ///   }
  /// }
  /// .impressionTrackableContainer()
  /// ```
  ///
  /// - Parameters:
  ///   - visibleArea: The region used for visibility checks. Defaults to `.ignoringSafeArea()`.
  ///   - cooltimeCache: The cache that records cooldowns. Pass the cache injected into a UIKit
  ///     tracker to share cooldowns with it. `nil` uses an in-memory cache owned by the
  ///     container's SwiftUI state.
  public func impressionTrackableContainer(
    visibleArea: VisibleAreaRegion = .ignoringSafeArea(),
    cooltimeCache: (any ImpressionCooltimeCache)? = nil,
  ) -> some View {
    modifier(
      ImpressionTrackingContainerModifier(
        visibleArea: visibleArea,
        cooltimeCache: cooltimeCache,
      )
    )
  }

  /// Registers this view for impression tracking inside an `.impressionTrackableContainer()`.
  ///
  /// A view is visible when its visible area is positive and its visible fraction
  /// meets `visibilityThreshold`. New visible entries fire impressions unless `cooltime`
  /// is still active. Leaving and reentering the visible region can produce another impression.
  ///
  /// With `tracksExit` enabled, an item whose entry fired receives `onImpressionExit`
  /// when it stops meeting the visibility requirement or leaves the visible set.
  /// Outstanding exits are also emitted on a best-effort basis when the container
  /// becomes inactive, such as when the app enters the background or the view disappears.
  ///
  /// - Parameters:
  ///   - id: The tracked item's unique identifier.
  ///   - visibilityThreshold: The minimum visible fraction, clamped to `0...1`. Defaults to `0.0`.
  ///   - tracksExit: Whether to track exits. Defaults to `false`.
  ///   - cooltime: The cooldown for repeated entries. `nil` disables cooldown checking.
  ///   - onImpressionEnter: Called when an impression is allowed for a new visible entry.
  ///   - onImpressionExit: Called when an entered item exits, if `tracksExit` is `true`.
  public func impressionTrackable(
    id: some Hashable,
    visibilityThreshold: CGFloat = 0.0,
    tracksExit: Bool = false,
    cooltime: ImpressionCooltime? = nil,
    onImpressionEnter: @escaping () -> Void,
    onImpressionExit: (() -> Void)? = nil,
  ) -> some View {
    modifier(
      ImpressionTrackableModifier(
        item: ImpressionItem(
          id: id,
          visibilityThreshold: visibilityThreshold,
          tracksExit: tracksExit,
          cooltime: cooltime,
        ),
        onImpressionEnter: onImpressionEnter,
        onImpressionExit: onImpressionExit,
      )
    )
  }

  /// Registers this view for impression tracking with a preconfigured `ImpressionItem`.
  ///
  /// An item whose entry fired also receives `onImpressionExit` when it exits
  /// if `item.tracksExit` is `true`.
  ///
  /// - Parameters:
  ///   - item: The item's identity, visibility threshold, exit-tracking option, and cooldown.
  ///   - onImpressionEnter: Called when an impression is allowed for a new visible entry.
  ///   - onImpressionExit: Called when an entered item exits, if `item.tracksExit` is `true`.
  public func impressionTrackable(
    item: ImpressionItem,
    onImpressionEnter: @escaping () -> Void,
    onImpressionExit: (() -> Void)? = nil,
  ) -> some View {
    modifier(
      ImpressionTrackableModifier(
        item: item,
        onImpressionEnter: onImpressionEnter,
        onImpressionExit: onImpressionExit,
      )
    )
  }
}

