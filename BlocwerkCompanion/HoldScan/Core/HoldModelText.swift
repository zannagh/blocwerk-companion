import Foundation

/// The text form of USD for one textured mesh, in metres. Written here because no system framework on the iPhone saves
/// a cut mesh together with its pictures.
enum HoldModelText {
    static func text(for model: HoldModelFile) -> String {
        let mesh = model.mesh
        return """
        #usda 1.0
        (
            defaultPrim = "Hold"
            metersPerUnit = 1
            upAxis = "Y"
        )

        def Xform "Hold" (
            kind = "component"
        )
        {
            def Mesh "Shape" (
                prepend apiSchemas = ["MaterialBindingAPI"]
            )
            {
                uniform bool doubleSided = 1
                uniform token subdivisionScheme = "none"
                int[] faceVertexCounts = [\(Array(repeating: "3", count: mesh.triangleCount).joined(separator: ","))]
                int[] faceVertexIndices = [\(mesh.indices.map(String.init).joined(separator: ","))]
                point3f[] points = [\(list(mesh.positions, digits: 6))]
                normal3f[] normals = [\(list(mesh.normals, digits: 3))] (
                    interpolation = "vertex"
                )
                texCoord2f[] primvars:st = [\(list(mesh.textureCoordinates))] (
                    interpolation = "vertex"
                )
                rel material:binding = </Hold/Material>
            }

        \(material(for: model))
        }

        """
    }

    private static func material(for model: HoldModelFile) -> String {
        let colour = model.colour == nil
            ? "color3f inputs:diffuseColor = (0.7, 0.7, 0.7)"
            : "color3f inputs:diffuseColor.connect = </Hold/Material/Colour.outputs:rgb>"
        let bumps = model.bumps == nil ? "" : "normal3f inputs:normal.connect = </Hold/Material/Bumps.outputs:rgb>"
        return """
            def Material "Material"
            {
                token outputs:surface.connect = </Hold/Material/Surface.outputs:surface>

                def Shader "Surface"
                {
                    uniform token info:id = "UsdPreviewSurface"
                    \(colour)
                    \(bumps)
                    float inputs:roughness = 0.8
                    token outputs:surface
                }

                def Shader "Coordinates"
                {
                    uniform token info:id = "UsdPrimvarReader_float2"
                    string inputs:varname = "st"
                    float2 outputs:result
                }
        \(texture("Colour", model.colour, isColour: true))
        \(texture("Bumps", model.bumps, isColour: false))
            }
        """
    }

    private static func texture(_ name: String, _ picture: StoredZip.Entry?, isColour: Bool) -> String {
        guard let picture else {
            return ""
        }
        let file = (picture.name as NSString).lastPathComponent
        let range = isColour ? "" : """

                    float4 inputs:scale = (2, 2, 2, 1)
                    float4 inputs:bias = (-1, -1, -1, 0)
        """
        return """
                def Shader "\(name)"
                {
                    uniform token info:id = "UsdUVTexture"
                    asset inputs:file = @textures/\(file)@
                    float2 inputs:st.connect = </Hold/Material/Coordinates.outputs:result>
                    token inputs:sourceColorSpace = "\(isColour ? "sRGB" : "raw")"\(range)
                    float3 outputs:rgb
                }
        """
    }

    private static func list(_ vectors: [SIMD3<Float>], digits: Int) -> String {
        vectors.map { "(\(number($0.x, digits)),\(number($0.y, digits)),\(number($0.z, digits)))" }
            .joined(separator: ",")
    }

    private static func list(_ vectors: [SIMD2<Float>]) -> String {
        vectors.map { "(\(number($0.x, 6)),\(number($0.y, 6)))" }.joined(separator: ",")
    }

    private static func number(_ value: Float, _ digits: Int) -> String {
        let factor = pow(10, Double(digits))
        return "\((Double(value) * factor).rounded() / factor)"
    }
}
