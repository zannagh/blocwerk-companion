#!/usr/bin/env swift
// Redraws the Blocwerk mark for the app: the three app icon variants and the image the
// onboarding screen shows. Run from the repository root: swift scripts/make-icon.swift
//
// The geometry and colours are those of the web app's 512 pixel icon (images/logo.png in the
// blocwerk repository), doubled. Every edge falls on a whole pixel, so nothing is resampled.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let side = 1024
let scale: CGFloat = 2

/// In pixels of the 512 pixel original, measured from the top left.
let outline = CGRect(x: 170, y: 140, width: 166, height: 232)
let holes = [
    CGRect(x: 214, y: 184, width: 78, height: 50),
    CGRect(x: 214, y: 278, width: 78, height: 50),
]

func srgb(_ hex: UInt32) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: 1)
}

/// Core Graphics counts rows from the bottom.
func scaled(_ rect: CGRect) -> CGRect {
    CGRect(
        x: rect.minX * scale, y: CGFloat(side) - rect.maxY * scale,
        width: rect.width * scale, height: rect.height * scale)
}

/// The mark on `background`, or on transparency without one.
func draw(mark: CGColor, background: CGColor?, space: CGColorSpace, alpha: CGImageAlphaInfo) -> CGImage {
    let context = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: alpha.rawValue)!
    context.setShouldAntialias(false)
    if let background {
        context.setFillColor(background)
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    }
    context.addRects([outline].map(scaled) + holes.map(scaled))
    context.setFillColor(mark)
    context.fillPath(using: .evenOdd)
    return context.makeImage()!
}

func write(_ image: CGImage, to path: String) {
    let url = URL(fileURLWithPath: path) as CFURL
    let destination = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        fatalError("could not write \(path)")
    }
    print("wrote \(path)")
}

let catalog = "BlocwerkCompanion/Assets.xcassets"
let colour = CGColorSpace(name: CGColorSpace.sRGB)!
let gray = CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!
let navy = srgb(0x16162A)
let coral = srgb(0xE94560)

// No alpha channel: App Store Connect rejects a default icon that has one.
let standard = draw(mark: coral, background: navy, space: colour, alpha: .noneSkipLast)
write(standard, to: "\(catalog)/AppIcon.appiconset/icon-1024.png")
write(standard, to: "\(catalog)/BrandMark.imageset/brand-mark.png")

// Dark: transparent, so that iOS puts its own dark background behind the mark.
let dark = draw(mark: coral, background: nil, space: colour, alpha: .premultipliedLast)
write(dark, to: "\(catalog)/AppIcon.appiconset/icon-1024-dark.png")

// Tinted: grayscale, which iOS colours with the user's tint.
let tinted = draw(
    mark: CGColor(gray: 1, alpha: 1), background: CGColor(gray: 0, alpha: 1),
    space: gray, alpha: .none)
write(tinted, to: "\(catalog)/AppIcon.appiconset/icon-1024-tinted.png")
