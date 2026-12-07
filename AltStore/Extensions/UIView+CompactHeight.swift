//
//  UIView+CompactHeight.swift
//  AltStore
//
//  Created by Riley Testut on 9/6/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

import UIKit

extension UIView
{
    var isExtraCompactHeight: Bool {
        // Use the current view size so folding, rotation, and window resizing are reflected.
        return self.bounds.height < 600
    }
    
    /// Wide = horizontally regular trait AND a genuinely wide container.
    /// Regular iPhone portrait and Duo cover (466pt) are .compact -> false;
    /// Duo unfolded (951pt) is .regular and >= 700 -> true.
    var isWideLayout: Bool {
        traitCollection.horizontalSizeClass == .regular && bounds.width >= 700
    }
    
    /// Capped width when wide, pristine width otherwise. The only way caps are applied:
    /// ungated widths fall back to bounds.width verbatim, so compact portrait is unchanged.
    func adaptiveContentWidth(_ maxWideWidth: CGFloat) -> CGFloat {
        isWideLayout ? min(bounds.width, maxWideWidth) : bounds.width
    }
}
