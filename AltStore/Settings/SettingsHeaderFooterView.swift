//
//  SettingsHeaderFooterView.swift
//  AltStore
//
//  Created by Riley Testut on 8/31/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

import UIKit

import Roxas

class SettingsHeaderFooterView: UITableViewHeaderFooterView
{
    @IBOutlet var primaryLabel: UILabel!
    @IBOutlet var secondaryLabel: UILabel!
    @IBOutlet var button: UIButton!
    
    @IBOutlet private var stackView: UIStackView!
    
    /// Distance from the bottom of the visible label/button to the bottom of the content view.
    /// SettingsViewController sets this to 0 for headers and 8 for footers, matching the classic
    /// layoutMargins.bottom behaviour.
    var bottomMargin: CGFloat = 0 {
        didSet {
            self.primaryBottomConstraint?.constant = -self.bottomMargin
            self.buttonBottomConstraint?.constant = -self.bottomMargin
            self.secondaryBottomConstraint?.constant = -self.bottomMargin
        }
    }
    
    private var primaryTrailingButtonConstraint: NSLayoutConstraint!
    private var primaryBottomConstraint: NSLayoutConstraint!
    private var buttonBottomConstraint: NSLayoutConstraint!
    private var secondaryBottomConstraint: NSLayoutConstraint!
    private var secondaryTopToPrimaryConstraint: NSLayoutConstraint!
    private var secondaryTopToContentConstraint: NSLayoutConstraint!
    
    override func awakeFromNib()
    {
        super.awakeFromNib()
        
        // The classic layout pinned a stack view (moved here from the nib's root view) to
        // contentView.layoutMarginsGuide. That guide follows the table's inherited margins,
        // and on reuse across tab appearances the labels ended up laying out at a narrower
        // width than the height measured for them (eventually truncating to "…" on the
        // folded Duo cover, whose safe area is inset by the side tab bar).
        //
        // Instead, take the labels and button out of the nib's stack views and constrain them
        // directly to the content view: horizontally to its safe area guide (30pt insets,
        // exactly the classic margins on a normal iPhone, and inside the side tab bar on the
        // Duo cover), vertically to the content view's top/bottom edges (8pt top, `bottomMargin`
        // above). No layoutMarginsGuide, no preservesSuperviewLayoutMargins, no stack sizing
        // at nib geometry, so the layout is identical — and stable — at any width and on reuse.
        let contentView = self.contentView
        contentView.layoutMargins = .zero
        contentView.preservesSuperviewLayoutMargins = false
        
        for view in [self.primaryLabel as UIView, self.secondaryLabel as UIView, self.button as UIView]
        {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }
        
        // The nib's stack views are now empty; remove them (and the inner stack with them).
        self.stackView?.removeFromSuperview()
        
        self.primaryLabel.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        self.button.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        
        let safeAreaGuide = contentView.safeAreaLayoutGuide
        
        // Title label: leading edge and top, never past the trailing safe-area inset or the button.
        self.primaryLabel.leadingAnchor.constraint(equalTo: safeAreaGuide.leadingAnchor, constant: 30).isActive = true
        self.primaryLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8).isActive = true
        self.primaryLabel.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaGuide.trailingAnchor, constant: -30).isActive = true
        self.primaryTrailingButtonConstraint = self.primaryLabel.trailingAnchor.constraint(lessThanOrEqualTo: self.button.leadingAnchor, constant: -8)
        self.primaryTrailingButtonConstraint.isActive = true
        
        // Button: trailing edge and top, baseline-aligned with the title (the classic inner
        // stack stretched both to the same height and centred their text, which aligns baselines
        // for these same-size fonts).
        self.button.trailingAnchor.constraint(equalTo: safeAreaGuide.trailingAnchor, constant: -30).isActive = true
        self.button.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8).isActive = true
        self.button.firstBaselineAnchor.constraint(equalTo: self.primaryLabel.firstBaselineAnchor).isActive = true
        
        // Detail label: full width inside the safe area, below the title when the title is
        // visible (header) or at the top when it is hidden (footer).
        self.secondaryLabel.leadingAnchor.constraint(equalTo: safeAreaGuide.leadingAnchor, constant: 30).isActive = true
        self.secondaryLabel.trailingAnchor.constraint(equalTo: safeAreaGuide.trailingAnchor, constant: -30).isActive = true
        self.secondaryTopToPrimaryConstraint = self.secondaryLabel.topAnchor.constraint(equalTo: self.primaryLabel.bottomAnchor)
        self.secondaryTopToContentConstraint = self.secondaryLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8)
        
        // Bottom edges: whichever of title/button/detail is visible determines the height.
        self.primaryBottomConstraint = self.primaryLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -self.bottomMargin)
        self.buttonBottomConstraint = self.button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -self.bottomMargin)
        self.secondaryBottomConstraint = self.secondaryLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -self.bottomMargin)
        
        // Sensible defaults matching a header with no button; prepare(...) re-runs this every
        // time the view is dequeued or measured.
        self.secondaryLabel.isHidden = true
        self.button.isHidden = true
        self.updateContentLayout()
    }
    
    /// Reconciles the toggleable constraints with the current hidden states. SettingsViewController
    /// calls this at the end of prepare(...) (both for dequeued views and for the prototype used
    /// to measure heights), so it is idempotent across reuse and reloads.
    func updateContentLayout()
    {
        guard self.primaryBottomConstraint != nil else { return }
        
        self.primaryBottomConstraint.isActive = !self.primaryLabel.isHidden
        self.buttonBottomConstraint.isActive = !self.button.isHidden
        self.secondaryBottomConstraint.isActive = !self.secondaryLabel.isHidden
        
        self.secondaryTopToPrimaryConstraint.isActive = !self.primaryLabel.isHidden
        self.secondaryTopToContentConstraint.isActive = self.primaryLabel.isHidden
        
        self.primaryTrailingButtonConstraint.isActive = !self.button.isHidden
    }
}
