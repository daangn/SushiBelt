//
//  Created by Jaxtyn Song on 3/25/26.
//  Copyright © 2026 Danggeun Market Inc. All rights reserved.
//

import SwiftUI

extension EnvironmentValues {

  /// The container's visible bounds in the global coordinate space.
  @Entry var impressionContainerFrame: CGRect = .zero

#if DEBUG
  /// IDs in the last processed visible snapshot, including cooldown-suppressed items.
  /// Used only by the debug overlay; this is not a record of fired callbacks.
  @Entry var impressedItemIDs: Set<AnyHashable> = []
#endif
}

