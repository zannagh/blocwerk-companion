/// A hold's shape lit as the website's viewer lights it (three.js): a hemisphere of white over 0x666666 at 2.2, a sun of
/// 1.2 that goes with the camera, a surface of roughness 0.8 without metal. Colours are linear; the sRGB target writes
/// them as the screen wants them. Compiled when first used, so a build needs no shader tools.
enum ProductModelShader {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct ProductUniforms {
        float4x4 viewProjection;
        float4 center;
        float4 eye;
        float4 sun;
        float4 color;
        // x: has a picture, y: has normals.
        float4 has;
    };

    struct ProductPoint {
        float4 position [[position]];
        float3 world;
        float3 normal;
        float2 uv;
    };

    vertex ProductPoint productVertex(uint id [[vertex_id]],
                                      const device packed_float3 *positions [[buffer(0)]],
                                      const device packed_float3 *normals [[buffer(1)]],
                                      const device packed_float2 *uvs [[buffer(2)]],
                                      constant ProductUniforms &u [[buffer(3)]]) {
        ProductPoint out;
        out.world = float3(positions[id]) - u.center.xyz;
        out.position = u.viewProjection * float4(out.world, 1);
        out.normal = u.has.y > 0 ? float3(normals[id]) : float3(0);
        out.uv = float2(uvs[id]);
        return out;
    }

    static float3 lit(float3 base, float3 n, float3 v, float3 l) {
        float3 sky = mix(float3(0.1329), float3(1.0), 0.5 * n.y + 0.5) * 2.2;
        float facing = saturate(dot(n, l));
        float sun = facing * 1.2;
        float3 h = normalize(l + v);
        float nv = saturate(dot(n, v)), nh = saturate(dot(n, h)), vh = saturate(dot(v, h));
        // Roughness 0.8.
        float a2 = 0.4096;
        float fresnel = exp2((-5.55473 * vh - 6.98316) * vh);
        float f = 0.04 * (1.0 - fresnel) + fresnel;
        float gv = facing * sqrt(a2 + (1.0 - a2) * nv * nv);
        float gl = nv * sqrt(a2 + (1.0 - a2) * facing * facing);
        float visibility = 0.5 / max(gv + gl, 1e-6);
        float denominator = nh * nh * (a2 - 1.0) + 1.0;
        float spread = a2 / (M_PI_F * denominator * denominator);
        return base * (sky + sun) / M_PI_F + sun * f * visibility * spread;
    }

    fragment float4 productFragment(ProductPoint in [[stage_in]],
                                    bool front [[front_facing]],
                                    constant ProductUniforms &u [[buffer(0)]],
                                    texture2d<float> picture [[texture(0)]]) {
        constexpr sampler smooth(filter::linear, mip_filter::linear, address::repeat);
        float3 base = u.color.rgb;
        if (u.has.x > 0) {
            base *= picture.sample(smooth, in.uv).rgb;
        }
        float3 v = normalize(u.eye.xyz - in.world);
        float3 n;
        if (u.has.y > 0) {
            // Both sides are drawn.
            n = normalize(in.normal) * (front ? 1.0 : -1.0);
        } else {
            n = normalize(cross(dfdx(in.world), dfdy(in.world)));
            n *= dot(n, v) < 0 ? -1.0 : 1.0;
        }
        return float4(lit(base, n, v, u.sun.xyz), 1);
    }
    """
}
