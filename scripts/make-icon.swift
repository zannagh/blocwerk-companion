#!/usr/bin/env swift
// Draws the placeholder app icon (a wall of holds). Usage: swift scripts/make-icon.swift <out.png>
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let side = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
// No alpha channel: App Store Connect rejects icons that have one.
let context = CGContext(
    data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
context.setFillColor(CGColor(srgbRed: 0.11, green: 0.13, blue: 0.16, alpha: 1))
context.fill(CGRect(x: 0, y: 0, width: side, height: side))

let holds: [(x: Int, y: Int, radius: Int)] = [
    (300, 240, 92), (680, 330, 66), (430, 520, 74), (730, 680, 98), (280, 780, 60),
]
context.setFillColor(CGColor(srgbRed: 0.98, green: 0.55, blue: 0.18, alpha: 1))
for hold in holds {
    context.fillEllipse(in: CGRect(
        x: hold.x - hold.radius, y: hold.y - hold.radius,
        width: hold.radius * 2, height: hold.radius * 2))
}

let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
let destination = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(destination, context.makeImage()!, nil)
exit(CGImageDestinationFinalize(destination) ? 0 : 1)
