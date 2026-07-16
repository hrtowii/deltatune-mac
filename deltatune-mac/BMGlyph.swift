import SwiftUI
import AppKit

struct BMGlyph {
    let x, y, width, height: Int
    let xOffset, yOffset: Int
    let xAdvance: Int
}

struct BMFont {
    let image: NSImage
    let glyphs: [Unicode.Scalar: BMGlyph]
    let lineHeight: Int
    let base: Int

    static func load(_ name: String) -> BMFont? {
        guard let fntURL = Bundle.init(identifier: "saccharine.deltatune-mac")?.url(forResource: name, withExtension: "fnt"),
              let raw = try? String(contentsOf: fntURL, encoding: .utf8)
        else {
            print("BMFont: could not find \(name).fnt in bundle")
            return nil
        }
        return parse(raw, named: name)
    }

    private static func parse(_ raw: String, named name: String) -> BMFont? {
        var lineHeight = 0
        var base = 0
        var glyphs: [Unicode.Scalar: BMGlyph] = [:]
        var pngName = "\(name).png"

        func fields(_ line: String) -> [String: String] {
            var result: [String: String] = [:]
            let pattern = #/(\w+)=("([^"]*)"|([\S]+))/#
            for match in line.matches(of: pattern) {
                let key = String(match.output.1)
                let value = match.output.3.map(String.init) ?? String(match.output.4 ?? "")
                result[key] = value
            }
            return result
        }

        for line in raw.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("common ") {
                let f = fields(trimmed)
                lineHeight = Int(f["lineHeight"] ?? "0") ?? 0
                base       = Int(f["base"]       ?? "0") ?? 0

            } else if trimmed.hasPrefix("page ") {
                let f = fields(trimmed)
                if let file = f["file"] { pngName = file }

            } else if trimmed.hasPrefix("char ") {
                let f = fields(trimmed)
                guard
                    let id  = Int(f["id"]       ?? ""),
                    let x   = Int(f["x"]        ?? ""),
                    let y   = Int(f["y"]        ?? ""),
                    let w   = Int(f["width"]    ?? ""),
                    let h   = Int(f["height"]   ?? ""),
                    let xo  = Int(f["xoffset"]  ?? "0"),
                    let yo  = Int(f["yoffset"]  ?? "0"),
                    let xa  = Int(f["xadvance"] ?? "0"),
                    let scalar = Unicode.Scalar(id)
                else { continue }

                glyphs[scalar] = BMGlyph(
                    x: x, y: y, width: w, height: h,
                    xOffset: xo, yOffset: yo, xAdvance: xa
                )
            }
        }

        let pngBase = URL(fileURLWithPath: pngName).deletingPathExtension().lastPathComponent
        if let image = NSImage(named: pngBase) ?? NSImage(named: name) {
            return BMFont(image: image, glyphs: glyphs, lineHeight: lineHeight, base: base)
        }
        if let url = Bundle.main.url(forResource: pngBase, withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return BMFont(image: img, glyphs: glyphs, lineHeight: lineHeight, base: base)
        }
        print("BMFont: could not find image '\(pngName)' for font '\(name)'")
        return nil
    }

    func measure(_ text: String) -> CGSize {
        var width: CGFloat = 0
        for scalar in text.unicodeScalars {
            if let g = glyphs[scalar] { width += CGFloat(g.xAdvance) }
        }
        return CGSize(width: width, height: CGFloat(lineHeight))
    }

    func cropGlyph(_ glyph: BMGlyph) -> CGImage? {
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let cg = bitmap.cgImage
        else { return nil }

        let scaleX = CGFloat(cg.width)  / image.size.width
        let scaleY = CGFloat(cg.height) / image.size.height

        let flippedY = CGFloat(cg.height) - CGFloat(glyph.y) * scaleY - CGFloat(glyph.height) * scaleY
        let srcRect = CGRect(
            x:      CGFloat(glyph.x)      * scaleX,
            y:      flippedY,
            width:  CGFloat(glyph.width)  * scaleX,
            height: CGFloat(glyph.height) * scaleY
        )
        return cg.cropping(to: srcRect)
    }
}


extension BMFont {
    func render(_ text: String, scale: CGFloat = 1) -> CGImage? {
        guard let atlasCG = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }

        let size = measure(text)
        guard size.width > 0, size.height > 0 else { return nil }

        let scaledW = Int(ceil(size.width  * scale))
        let scaledH = Int(ceil(size.height * scale))
        guard scaledW > 0, scaledH > 0 else { return nil }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: scaledW,
            height: scaledH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        ctx.setShouldAntialias(false)
        ctx.interpolationQuality = .none
// lets not ask too many questions
        ctx.translateBy(x: CGFloat(scaledW), y: CGFloat(scaledH))
        ctx.scaleBy(x: -1, y: -1)
        

        var cursorX: CGFloat = 0

        for scalar in text.unicodeScalars.reversed() {
            guard let glyph = glyphs[scalar] else {
                cursorX += CGFloat(lineHeight) * 0.5
                continue
            }

            let scaleX = CGFloat(atlasCG.width)  / image.size.width
            let scaleY = CGFloat(atlasCG.height) / image.size.height

            let srcX =      CGFloat(glyph.x)      * scaleX
            let srcY =      CGFloat(glyph.y)      * scaleY
            let srcW =      CGFloat(glyph.width)  * scaleX
            let srcH =      CGFloat(glyph.height) * scaleY
            let srcRect = CGRect(x: srcX, y: srcY, width: srcW, height: srcH)

            guard let glyphImage = atlasCG.cropping(to: srcRect) else {
                cursorX += CGFloat(glyph.xAdvance)
                continue
            }

            let destX = round((cursorX + CGFloat(glyph.xOffset)) * scale)
            let destY = round(CGFloat(glyph.yOffset) * scale)
            let destW = round(CGFloat(glyph.width)  * scale)
            let destH = round(CGFloat(glyph.height) * scale)
            ctx.saveGState()

            ctx.translateBy(
                x: destX + destW,
                y: destY + destH
            )
            ctx.scaleBy(x: -1, y: -1)
// lets not ask too many questions
            ctx.draw(
                glyphImage,
                in: CGRect(x: 0, y: 0, width: destW, height: destH)
            )

            ctx.restoreGState()
//            ctx.draw(glyphImage, in: CGRect(
//                x: destX, y: destY, width: destW, height: destH
//            ))

            cursorX += CGFloat(glyph.xAdvance)
        }
        return ctx.makeImage()
    }
}
struct BitmapText: View {
    let text: String
    let font: BMFont
    var scale: CGFloat = 1
    var color: Color = .white

    var body: some View {
        let naturalSize = font.measure(text)
        let scaledSize = CGSize(
            width:  naturalSize.width  * scale,
            height: naturalSize.height * scale
        )

        if let cgImage = font.render(text, scale: scale) {
            Image(nsImage: NSImage(cgImage: cgImage, size: CGSize(width: cgImage.width, height: cgImage.height)))
                .resizable()
                .interpolation(.none)
                .antialiased(false)
                .frame(width: scaledSize.width, height: scaledSize.height)
                .colorMultiply(color == .clear ? .white : color)
        } else {
            Color.clear
                .frame(width: scaledSize.width, height: scaledSize.height)
        }
    }
}

extension BitmapText {
    init?(_ text: String, fontNamed name: String, scale: CGFloat = 1, color: Color = .white) {
        guard let font = BMFont.load(name) else { return nil }
        self.text  = text
        self.font  = font
        self.scale = scale
        self.color = color
    }
}


@Observable
final class BMFontCache {
    static let shared = BMFontCache()
    private var cache: [String: BMFont] = [:]

    func font(named name: String) -> BMFont? {
        if let hit = cache[name] { return hit }
        let f = BMFont.load(name)
        cache[name] = f
        return f
    }
}

extension String {
    func replacingMusicTags() -> String {
        return self
            .replacingOccurrences(of: "<music>", with: "♪") // look im lazy to paste
    }
}

#Preview {
    if let font = BMFont.load("MusicTitleFont") {
        VStack(spacing: 8) {
            BitmapText(text: "Field of Hopes and Dreams <music>".replacingMusicTags(), font: font, scale: 2)
            BitmapText(text: "Toby Fox", font: font, scale: 2, color: .blue)
        }
        .padding()
        .background(.black)
    } else {
        Text("Font not found")
    }
}
