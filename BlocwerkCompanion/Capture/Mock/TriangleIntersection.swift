import simd

extension SurfaceTriangle {
    /// Distance along the ray to the triangle (Möller–Trumbore), or nil when it misses.
    func intersection(with ray: Ray) -> Float? {
        let edge1 = b - a
        let edge2 = c - a
        let p = simd_cross(ray.direction, edge2)
        let determinant = simd_dot(edge1, p)
        guard abs(determinant) > 1e-8 else {
            return nil
        }
        let inverse = 1 / determinant
        let s = ray.origin - a
        let u = simd_dot(s, p) * inverse
        guard u >= 0, u <= 1 else {
            return nil
        }
        let q = simd_cross(s, edge1)
        let v = simd_dot(ray.direction, q) * inverse
        guard v >= 0, u + v <= 1 else {
            return nil
        }
        let distance = simd_dot(edge2, q) * inverse
        return distance > 1e-4 ? distance : nil
    }
}
