//
//  InsetGroupTableViewCell.swift
//  AltStore
//
//  Created by Riley Testut on 8/31/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

import UIKit

extension InsetGroupTableViewCell
{
    @objc enum Style: Int
    {
        case single
        case top
        case middle
        case bottom
    }
}

class InsetGroupTableViewCell: UITableViewCell
{
#if !TARGET_INTERFACE_BUILDER
    @IBInspectable var style: Style = .single {
        didSet {
            self.update()
        }
    }
#else
    @IBInspectable var style: Int = 0
#endif
    
    @IBInspectable var isSelectable: Bool = false
    
    /// Extra horizontal inset applied on top of the default 15pt margins, e.g. to keep the rounded
    /// background inside the safe area on the folded Duo cover or within a capped column when wide.
    /// Only the pill and separator move; the cell content keeps its normal margins.
    var additionalHorizontalInsets: (leading: CGFloat, trailing: CGFloat) = (0, 0) {
        didSet {
            guard oldValue.leading != self.additionalHorizontalInsets.leading ||
                  oldValue.trailing != self.additionalHorizontalInsets.trailing else { return }
            self.updateHorizontalInsets()
        }
    }
    
    /// Extra horizontal inset applied to the cell content (labels, switch, chevron, detail text)
    /// on top of its normal 30pt layout margins. SettingsViewController sets this only in the
    /// wide (unfolded Duo) layout, so the content sits ~15pt inside the capped pill on both
    /// sides. It is always (0, 0) in every other layout, so the folded Duo cover and regular
    /// iPhone layouts are untouched.
    var additionalContentHorizontalInsets: (leading: CGFloat, trailing: CGFloat) = (0, 0) {
        didSet {
            guard oldValue.leading != self.additionalContentHorizontalInsets.leading ||
                  oldValue.trailing != self.additionalContentHorizontalInsets.trailing else { return }
            self.updateContentHorizontalInsets()
        }
    }
    
    private var defaultContentViewMargins: NSDirectionalEdgeInsets = .zero
    
    private let separatorView = UIView()
    private let insetView = UIView()
    
    private var insetViewLeadingConstraint: NSLayoutConstraint!
    private var insetViewTrailingConstraint: NSLayoutConstraint!
    private var separatorViewLeadingConstraint: NSLayoutConstraint!
    private var separatorViewTrailingConstraint: NSLayoutConstraint!
    
    override func awakeFromNib()
    {
        super.awakeFromNib()
        
        self.selectionStyle = .none
        
        // Capture the pristine content margins (30pt leading/trailing from the storyboard)
        // before anything touches them, so wide-layout insets can be added on top of -- and
        // later removed back to -- exactly this value.
        self.defaultContentViewMargins = self.contentView.directionalLayoutMargins
        
        self.separatorView.translatesAutoresizingMaskIntoConstraints = false
        self.separatorView.backgroundColor = UIColor.white.withAlphaComponent(0.25)
        self.addSubview(self.separatorView)
        
        self.insetView.layer.masksToBounds = true
        self.insetView.layer.cornerRadius = 16
        
        // Get the preferred background color from Interface Builder.
        self.insetView.backgroundColor = self.backgroundColor
        self.backgroundColor = nil
        
        self.insetView.translatesAutoresizingMaskIntoConstraints = false
        self.addSubview(self.insetView)
        self.sendSubviewToBack(self.insetView)
        
        self.insetViewLeadingConstraint = self.insetView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 15)
        self.insetViewTrailingConstraint = self.insetView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -15)
        self.separatorViewLeadingConstraint = self.separatorView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 30)
        self.separatorViewTrailingConstraint = self.separatorView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -30)
        
        NSLayoutConstraint.activate([self.insetViewLeadingConstraint, self.insetViewTrailingConstraint,
                                     self.insetView.topAnchor.constraint(equalTo: self.topAnchor),
                                     self.insetView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
                                     self.separatorViewLeadingConstraint, self.separatorViewTrailingConstraint,
                                     self.separatorView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
                                     self.separatorView.heightAnchor.constraint(equalToConstant: 1)])
        
        // Apply any insets assigned before awakeFromNib (normally none).
        self.updateHorizontalInsets()
        self.updateContentHorizontalInsets()
        
        self.update()
    }
    
    override func layoutSubviews()
    {
        super.layoutSubviews()
        
        if #available(iOS 26, *)
        {
            self.insetView.layer.cornerRadius = self.insetView.bounds.height / 2
        }
    }
    
    override func setSelected(_ selected: Bool, animated: Bool)
    {
        super.setSelected(selected, animated: animated)
        
        if animated
        {
            UIView.animate(withDuration: 0.4) {
                self.update()
            }
        }
        else
        {
            self.update()
        }
    }
    
    override func setHighlighted(_ highlighted: Bool, animated: Bool)
    {
        super.setHighlighted(highlighted, animated: animated)
        
        if animated
        {
            UIView.animate(withDuration: 0.4) {
                self.update()
            }
        }
        else
        {
            self.update()
        }
    }
}

private extension InsetGroupTableViewCell
{
    func updateHorizontalInsets()
    {
        guard self.insetViewLeadingConstraint != nil else { return }
        
        let leading = 15 + self.additionalHorizontalInsets.leading
        let trailing = 15 + self.additionalHorizontalInsets.trailing
        
        self.insetViewLeadingConstraint.constant = leading
        self.insetViewTrailingConstraint.constant = -trailing
        self.separatorViewLeadingConstraint.constant = leading + 15
        self.separatorViewTrailingConstraint.constant = -(trailing + 15)
    }
    
    func updateContentHorizontalInsets()
    {
        // Every prototype cell in Settings.storyboard pins its content to the content view's
        // leading/trailing layout margins (built-in labels included), and the pill sits 15pt
        // inside those margins. Adding the wide-layout inset to the captured pristine margins
        // therefore moves the content to ~15pt inside the pill on both sides. With a (0, 0)
        // inset this restores the pristine margins exactly.
        var margins = self.defaultContentViewMargins
        margins.leading += self.additionalContentHorizontalInsets.leading
        margins.trailing += self.additionalContentHorizontalInsets.trailing
        
        guard margins.leading != self.contentView.directionalLayoutMargins.leading ||
              margins.trailing != self.contentView.directionalLayoutMargins.trailing else { return }
        
        self.contentView.directionalLayoutMargins = margins
    }
    
    func update()
    {
        switch self.style
        {
        case .single:
            self.insetView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
            self.separatorView.isHidden = true
            
        case .top:
            self.insetView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
            self.separatorView.isHidden = false
            
        case .middle:
            self.insetView.layer.maskedCorners = []
            self.separatorView.isHidden = false
            
        case .bottom:
            self.insetView.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
            self.separatorView.isHidden = true
        }
        
        if self.isSelectable && (self.isHighlighted || self.isSelected)
        {
            self.insetView.backgroundColor = UIColor.white.withAlphaComponent(0.55)
        }
        else
        {
            self.insetView.backgroundColor = UIColor.white.withAlphaComponent(0.25)
        }
    }
}
