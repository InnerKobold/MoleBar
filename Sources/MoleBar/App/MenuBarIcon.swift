import AppKit

enum MenuBarIcon {
    static let templateImage: NSImage = makeTemplateImage()

    private static func makeTemplateImage() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else {
                return false
            }

            context.setShouldAntialias(true)
            NSColor.black.setFill()
            NSColor.black.setStroke()

            // Minimalist geometric mole head & nose emblem:
            // Rounded dome head silhouette
            let headPath = NSBezierPath()
            headPath.move(to: NSPoint(x: 3.0, y: 4.5))
            headPath.curve(
                to: NSPoint(x: 9.0, y: 14.5),
                controlPoint1: NSPoint(x: 3.0, y: 10.8),
                controlPoint2: NSPoint(x: 5.4, y: 14.5)
            )
            headPath.curve(
                to: NSPoint(x: 15.0, y: 4.5),
                controlPoint1: NSPoint(x: 12.6, y: 14.5),
                controlPoint2: NSPoint(x: 15.0, y: 10.8)
            )
            headPath.line(to: NSPoint(x: 13.0, y: 3.2))
            headPath.curve(
                to: NSPoint(x: 5.0, y: 3.2),
                controlPoint1: NSPoint(x: 11.2, y: 2.3),
                controlPoint2: NSPoint(x: 6.8, y: 2.3)
            )
            headPath.close()

            headPath.lineWidth = 1.4
            headPath.lineJoinStyle = .round
            headPath.stroke()

            // Distinct star-nose / snout highlight at bottom center
            let noseRect = NSRect(x: 7.4, y: 5.2, width: 3.2, height: 2.3)
            let nosePath = NSBezierPath(ovalIn: noseRect)
            nosePath.fill()

            // Subtle whiskers / digging claw accents on each side
            let leftWhisker = NSBezierPath()
            leftWhisker.move(to: NSPoint(x: 5.3, y: 6.8))
            leftWhisker.line(to: NSPoint(x: 1.8, y: 7.5))
            leftWhisker.move(to: NSPoint(x: 5.3, y: 5.5))
            leftWhisker.line(to: NSPoint(x: 2.0, y: 5.1))
            leftWhisker.lineWidth = 1.2
            leftWhisker.lineCapStyle = .round
            leftWhisker.stroke()

            let rightWhisker = NSBezierPath()
            rightWhisker.move(to: NSPoint(x: 12.7, y: 6.8))
            rightWhisker.line(to: NSPoint(x: 16.2, y: 7.5))
            rightWhisker.move(to: NSPoint(x: 12.7, y: 5.5))
            rightWhisker.line(to: NSPoint(x: 16.0, y: 5.1))
            rightWhisker.lineWidth = 1.2
            rightWhisker.lineCapStyle = .round
            rightWhisker.stroke()

            // Tiny squinting eyes
            let leftEye = NSBezierPath(ovalIn: NSRect(x: 6.0, y: 9.4, width: 1.5, height: 1.5))
            let rightEye = NSBezierPath(ovalIn: NSRect(x: 10.5, y: 9.4, width: 1.5, height: 1.5))
            leftEye.fill()
            rightEye.fill()

            _ = rect
            return true
        }
        image.isTemplate = true
        return image
    }
}
