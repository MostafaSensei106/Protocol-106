package valueobject

import "math"

type Vec3 struct {
	X float64 `json:"x"`
	Y float64 `json:"y"`
	Z float64 `json:"z"`
}

func (v Vec3) Add(other Vec3) Vec3 {
	return Vec3{X: v.X + other.X, Y: v.Y + other.Y, Z: v.Z + other.Z}
}

func (v Vec3) Sub(other Vec3) Vec3 {
	return Vec3{X: v.X - other.X, Y: v.Y - other.Y, Z: v.Z - other.Z}
}

func (v Vec3) Scale(scalar float64) Vec3 {
	return Vec3{X: v.X * scalar, Y: v.Y * scalar, Z: v.Z * scalar}
}

func (v Vec3) Length() float64 {
	return math.Sqrt(v.Dot(v))
}

func (v Vec3) Normalize() Vec3 {
	l := v.Length()
	if l == 0 {
		return Vec3{}
	}
	return Vec3{X: v.X / l, Y: v.Y / l, Z: v.Z / l}
}

func (v Vec3) Dot(other Vec3) float64 {
	return v.X*other.X + v.Y*other.Y + v.Z*other.Z
}

func (v Vec3) DistanceTo(other Vec3) float64 {
	return v.Sub(other).Length()
}

func (v Vec3) Cross(other Vec3) Vec3 {
	return Vec3{X: v.Y*other.Z - v.Z*other.Y, Y: v.Z*other.X - v.X*other.Z, Z: v.X*other.Y - v.Y*other.X}
}

func Direction(yaw, pitch float64) Vec3 {
	return Vec3{X: math.Cos(yaw) * math.Cos(pitch), Y: math.Sin(yaw) * math.Cos(pitch), Z: math.Sin(pitch)}
}

type AABB3D struct {
	Min Vec3 `json:"min"`
	Max Vec3 `json:"max"`
}

func (b AABB3D) Contains(p Vec3) bool {
	return p.X >= b.Min.X && p.X <= b.Max.X && p.Y >= b.Min.Y && p.Y <= b.Max.Y && p.Z >= b.Min.Z && p.Z <= b.Max.Z
}

func (b AABB3D) ClosestPoint(p Vec3) Vec3 {
	return Vec3{X: math.Max(b.Min.X, math.Min(p.X, b.Max.X)), Y: math.Max(b.Min.Y, math.Min(p.Y, b.Max.Y)), Z: math.Max(b.Min.Z, math.Min(p.Z, b.Max.Z))}
}
