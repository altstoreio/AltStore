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
    /// SettingsViewController sets this per role (see prepare(_:for:isHeader:)): 6 for a header
    /// without a button, 0 for a header with a button, and 8 for a footer. The header values
    /// reproduce the classic layout's glyph-to-pill gap (see topMargin below).
    var bottomMargin: CGFloat = 0 {
        didSet {
            self.primaryBottomConstraint?.constant = -self.bottomMargin
            self.buttonBottomConstraint?.constant = -self.bottomMargin
            self.secondaryBottomConstraint?.constant = -self.bottomMargin
        }
    }
    
    /// Distance from the top of the content view to the visible label/button. SettingsViewController
    /// sets this per role (see prepare(_:for:isHeader:)): 14 for a header without a button, and 8
    /// for a header with a button and for footers.
    ///
    /// Why 14/6 for button-less headers: in the classic layout the title label sat in a 29pt-tall
    /// stack frame (8pt top margin + 0pt bottom margin = a 37pt header), so its glyphs were centred
    /// with ~9-10pt of padding above and below them -- measured on iPhone 17, header glyphs sat
    /// 10.0pt above the pill and 17.3pt below the header's top edge. The direct constraints here give
    /// a button-less label only its 17pt intrinsic height (~3-4pt of glyph padding), so with the old
    /// 8/0 insets the glyphs nearly touched the pill (4.0pt). 14pt top + 6pt bottom restores the
    /// classic glyph positions (17.3pt / 10.0pt) and the classic 37pt header height (14 + 17 + 6).
    /// A header with a button needs no correction: the 29pt button already stretches the label to
    /// the classic 29pt frame, so its classic 8/0 insets (37pt total) are kept unchanged.
    var topMargin: CGFloat = 8 {
        didSet {
            self.primaryTopConstraint?.constant = self.topMargin
            self.buttonTopConstraint?.constant = self.topMargin
            self.secondaryTopToContentConstraint?.constant = self.topMargin
        }
    }
    
    /// Extra horizontal inset applied on top of the classic 30pt inset from the safe-area edges.
    /// SettingsViewController sets this only in the wide (unfolded Duo) layout, where it narrows
    /// the labels to the capped 640pt column so they align with the text inside the row pills
    /// (pill leading + 15pt, pill trailing - 15pt). It is always (0, 0) in every other layout, so
    /// the folded Duo cover and regular iPhone layouts keep their exact 30pt constants.
    var additionalHorizontalInsets: (leading: CGFloat, trailing: CGFloat) = (0, 0) {
        didSet {
            guard oldValue.leading != self.additionalHorizontalInsets.leading ||
                  oldValue.trailing != self.additionalHorizontalInsets.trailing else { return }
            self.updateHorizontalInsets()
        }
    }
    
    private var primaryLeadingConstraint: NSLayoutConstraint!
    private var primaryTrailingSafeConstraint: NSLayoutConstraint!
    private var primaryTrailingButtonConstraint: NSLayoutConstraint!
    private var buttonTrailingConstraint: NSLayoutConstraint!
    private var secondaryLeadingConstraint: NSLayoutConstraint!
    private var secondaryTrailingConstraint: NSLayoutConstraint!
    private var primaryTopConstraint: NSLayoutConstraint!
    private var buttonTopConstraint: NSLayoutConstraint!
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
        // Duo cover), vertically to the content view's top/bottom edges (`topMargin` above the
        // visible label/button, `bottomMargin` below it; SettingsViewController sets both per
        // role in prepare(...)). No layoutMarginsGuide, no preservesSuperviewLayoutMargins, no stack sizing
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
        self.primaryLeadingConstraint = self.primaryLabel.leadingAnchor.constraint(equalTo: safeAreaGuide.leadingAnchor, constant: 30)
        self.primaryLeadingConstraint.isActive = true
        self.primaryTopConstraint = self.primaryLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: self.topMargin)
        self.primaryTopConstraint.isActive = true
        self.primaryTrailingSafeConstraint = self.primaryLabel.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaGuide.trailingAnchor, constant: -30)
        self.primaryTrailingSafeConstraint.isActive = true
        self.primaryTrailingButtonConstraint = self.primaryLabel.trailingAnchor.constraint(lessThanOrEqualTo: self.button.leadingAnchor, constant: -8)
        self.primaryTrailingButtonConstraint.isActive = true
        
        // Button: trailing edge and top, baseline-aligned with the title (the classic inner
        // stack stretched both to the same height and centred their text, which aligns baselines
        // for these same-size fonts).
        self.buttonTrailingConstraint = self.button.trailingAnchor.constraint(equalTo: safeAreaGuide.trailingAnchor, constant: -30)
        self.buttonTrailingConstraint.isActive = true
        self.buttonTopConstraint = self.button.topAnchor.constraint(equalTo: contentView.topAnchor, constant: self.topMargin)
        self.buttonTopConstraint.isActive = true
        self.button.firstBaselineAnchor.constraint(equalTo: self.primaryLabel.firstBaselineAnchor).isActive = true
        
        // Detail label: full width inside the safe area, below the title when the title is
        // visible (header) or at the top when it is hidden (footer).
        self.secondaryLeadingConstraint = self.secondaryLabel.leadingAnchor.constraint(equalTo: safeAreaGuide.leadingAnchor, constant: 30)
        self.secondaryLeadingConstraint.isActive = true
        self.secondaryTrailingConstraint = self.secondaryLabel.trailingAnchor.constraint(equalTo: safeAreaGuide.trailingAnchor, constant: -30)
        self.secondaryTrailingConstraint.isActive = true
        self.secondaryTopToPrimaryConstraint = self.secondaryLabel.topAnchor.constraint(equalTo: self.primaryLabel.bottomAnchor)
        self.secondaryTopToContentConstraint = self.secondaryLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: self.topMargin)
        
        // Bottom edges: whichever of title/button/detail is visible determines the height.
        self.primaryBottomConstraint = self.primaryLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -self.bottomMargin)
        self.buttonBottomConstraint = self.button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -self.bottomMargin)
        self.secondaryBottomConstraint = self.secondaryLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -self.bottomMargin)
        
        // Sensible defaults matching a header with no button; prepare(...) re-runs this every
        // time the view is dequeued or measured.
        self.secondaryLabel.isHidden = true
        self.button.isHidden = true
        self.updateContentLayout()
        
        // Apply any insets assigned before awakeFromNib (normally none = the classic 30pt).
        self.updateHorizontalInsets()
    }
    
    /// Re-applies the 30pt classic inset plus `additionalHorizontalInsets` to every horizontal
    /// constraint. Idempotent: the constants are absolute, never accumulated, so reuse across
    /// tabs and folds cannot shrink the labels further.
    func updateHorizontalInsets()
    {
        guard self.primaryLeadingConstraint != nil else { return }
        
        let leading = 30 + self.additionalHorizontalInsets.leading
        let trailing = 30 + self.additionalHorizontalInsets.trailing
        
        self.primaryLeadingConstraint.constant = leading
        self.primaryTrailingSafeConstraint.constant = -trailing
        self.buttonTrailingConstraint.constant = -trailing
        self.secondaryLeadingConstraint.constant = leading
        self.secondaryTrailingConstraint.constant = -trailing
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
