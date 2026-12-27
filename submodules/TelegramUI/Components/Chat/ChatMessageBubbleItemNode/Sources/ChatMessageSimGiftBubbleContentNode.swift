import Foundation
import UIKit
import AsyncDisplayKit
import Display
import ChatMessageBubbleContentNode
import ChatMessageItemCommon

struct SimGift {
    let name: String
    let number: String

    // Matches the whole message only, e.g. "!gift PlushPepe-1348"
    static func parse(_ text: String) -> SimGift? {
        let pattern = "^!gift\\s+(\\p{L}[\\p{L}\\p{N} '’]{0,39})-(\\d{1,9})$"
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              let nameRange = Range(match.range(at: 1), in: trimmed),
              let numberRange = Range(match.range(at: 2), in: trimmed) else {
            return nil
        }
        let name = String(trimmed[nameRange]).replacingOccurrences(of: "([a-z])([A-Z])", with: "$1 $2", options: .regularExpression)
        return SimGift(name: name, number: String(trimmed[numberRange]))
    }
}

private final class SimGiftCardView: UIView {
    private let art = UIView()
    private let gradient = CAGradientLayer()
    private let box = UILabel()
    private let mark = UILabel()
    private let title = UILabel()
    private let subtitle = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.art.clipsToBounds = true
        self.art.layer.cornerRadius = 14.0
        self.gradient.colors = [UIColor.systemTeal.cgColor, UIColor.systemIndigo.cgColor]
        self.art.layer.addSublayer(self.gradient)

        self.box.text = "🎁"
        self.box.font = UIFont.systemFont(ofSize: 96.0)
        self.box.textAlignment = .center
        self.art.addSubview(self.box)

        self.mark.text = "SIMULATION"
        self.mark.font = UIFont.systemFont(ofSize: 44.0, weight: .black)
        self.mark.textColor = UIColor.white.withAlphaComponent(0.85)
        self.mark.shadowColor = UIColor.black.withAlphaComponent(0.6)
        self.mark.shadowOffset = CGSize(width: 0.0, height: 2.0)
        self.mark.textAlignment = .center
        self.mark.adjustsFontSizeToFitWidth = true
        self.art.addSubview(self.mark)

        self.title.font = UIFont.systemFont(ofSize: 18.0, weight: .bold)
        self.title.textColor = .label
        self.subtitle.font = UIFont.systemFont(ofSize: 13.0)
        self.subtitle.textColor = .secondaryLabel

        for view in [self.art, self.title, self.subtitle] {
            self.addSubview(view)
        }
        self.backgroundColor = .secondarySystemBackground
        self.layer.cornerRadius = 18.0
        self.isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(_ gift: SimGift) {
        self.title.text = "\(gift.name) #\(gift.number)"
        self.subtitle.text = "Simulated card · not a real gift"
        self.animate()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side = self.bounds.width - 16.0
        self.art.frame = CGRect(x: 8.0, y: 8.0, width: side, height: self.bounds.height - 72.0)
        self.gradient.frame = self.art.bounds
        self.box.bounds = CGRect(x: 0.0, y: 0.0, width: 130.0, height: 130.0)
        self.box.center = CGPoint(x: self.art.bounds.midX, y: self.art.bounds.midY)
        self.mark.transform = .identity
        self.mark.bounds = CGRect(x: 0.0, y: 0.0, width: self.art.bounds.width * 1.05, height: 60.0)
        self.mark.center = self.box.center
        self.mark.transform = CGAffineTransform(rotationAngle: -.pi / 6.0)
        self.title.frame = CGRect(x: 14.0, y: self.art.frame.maxY + 8.0, width: side - 12.0, height: 24.0)
        self.subtitle.frame = CGRect(x: 14.0, y: self.title.frame.maxY + 2.0, width: side - 12.0, height: 18.0)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        self.animate()
    }

    private func animate() {
        let float = CABasicAnimation(keyPath: "transform.scale")
        float.fromValue = 0.92
        float.toValue = 1.08
        float.duration = 1.2
        float.autoreverses = true
        float.repeatCount = .infinity
        self.box.layer.add(float, forKey: "float")

        let shift = CABasicAnimation(keyPath: "colors")
        shift.toValue = [UIColor.systemPurple.cgColor, UIColor.systemPink.cgColor]
        shift.duration = 3.0
        shift.autoreverses = true
        shift.repeatCount = .infinity
        self.gradient.add(shift, forKey: "shift")
    }
}

public final class ChatMessageSimGiftBubbleContentNode: ChatMessageBubbleContentNode {
    private var cardView: SimGiftCardView?

    required public init() {
        super.init()
    }

    required public init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func asyncLayoutContent() -> (_ item: ChatMessageBubbleContentItem, _ layoutConstants: ChatMessageItemLayoutConstants, _ preparePosition: ChatMessageBubblePreparePosition, _ messageSelection: Bool?, _ constrainedSize: CGSize, _ avatarInset: CGFloat) -> (ChatMessageBubbleContentProperties, unboundSize: CGSize?, maxWidth: CGFloat, layout: (CGSize, ChatMessageBubbleContentPosition) -> (CGFloat, (CGFloat) -> (CGSize, (ListViewItemUpdateAnimation, Bool, ListViewItemApply?) -> Void))) {
        return { item, _, _, _, _, _ in
            let gift = SimGift.parse(item.message.text)
            let properties = ChatMessageBubbleContentProperties(hidesSimpleAuthorHeader: false, headerSpacing: 0.0, hidesBackground: .never, forceFullCorners: false, forceAlignment: .none)

            return (properties, nil, CGFloat.greatestFiniteMagnitude, { constrainedSize, _ in
                let width = min(260.0, constrainedSize.width)
                return (width, { boundingWidth in
                    return (CGSize(width: boundingWidth, height: 308.0), { [weak self] _, _, _ in
                        guard let self = self, let gift = gift else {
                            return
                        }
                        let card: SimGiftCardView
                        if let current = self.cardView {
                            card = current
                        } else {
                            card = SimGiftCardView(frame: .zero)
                            self.cardView = card
                            self.view.addSubview(card)
                        }
                        card.frame = CGRect(x: 4.0, y: 4.0, width: boundingWidth - 8.0, height: 300.0)
                        card.update(gift)
                    })
                })
            })
        }
    }
}
