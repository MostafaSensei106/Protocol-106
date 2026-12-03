package entity

import (
	"math"

	"app/game/domain/valueobject"
)

type WallMaterial uint8

const (
	MaterialSolid WallMaterial = iota // Impenetrable outer walls
	MaterialConcrete
	MaterialBrick
	MaterialWood
	MaterialGlass
	MaterialMetal
	MaterialStone
	MaterialSteel
	MaterialPlastic
	MaterialWater
	MaterialIce
	MaterialDirt
	MaterialSand
	MaterialGravel
	MaterialAsphalt
	MaterialRubber
	MaterialFabric
	MaterialLeather
	MaterialPaper
	MaterialCardboard
	MaterialFoam
	MaterialClay
	MaterialMarble
	MaterialGranite
	MaterialSlate
	MaterialTile
	MaterialCeramic
	MaterialPlaster
	MaterialPaint
	MaterialWallpaper
	MaterialVinyl
	MaterialCork
	MaterialBamboo
	MaterialRattan
	MaterialWicker
	MaterialStraw
	MaterialHay
	MaterialThatch
	MaterialReed
	MaterialPalm
	MaterialCoconut
	MaterialBananaLeaf
)

type Wall struct {
	ID        uint32
	MinX      float64
	MinY      float64
	MaxX      float64
	MaxY      float64
	MinZ      float64
	MaxZ      float64
	Material  WallMaterial
	Thickness float64
	BlocksLOS bool
}

func (w Wall) Width() float64  { return w.MaxX - w.MinX }
func (w Wall) Height() float64 { return w.MaxY - w.MinY }

type GameMap struct {
	Name      string
	Width     float64
	Height    float64
	Depth     float64
	CellSize  float64
	Cols      int
	Rows      int
	Walls     []Wall
	grid      [][]uint32
	TSpawns   []valueobject.Vec3
	CTSpawns  []valueobject.Vec3
	BombSiteA AABBZone
	BombSiteB AABBZone
	BuyZoneT  AABBZone
	BuyZoneCT AABBZone
}

type AABBZone struct {
	MinX, MinY, MaxX, MaxY float64
	MinZ, MaxZ             float64
}

func (z AABBZone) Contains(pos valueobject.Vec3) bool {
	maxZ := z.MaxZ
	if maxZ == 0 && z.MinZ == 0 {
		maxZ = 128
	}
	return pos.X >= z.MinX && pos.X <= z.MaxX && pos.Y >= z.MinY && pos.Y <= z.MaxY && pos.Z >= z.MinZ && pos.Z <= maxZ
}

func NewGameMap(name string, width, height, cellSize float64, walls []Wall, tSpawns, ctSpawns []valueobject.Vec3) *GameMap {
	cols := int(math.Ceil(width / cellSize))
	rows := int(math.Ceil(height / cellSize))
	grid := make([][]uint32, cols*rows)

	for idx := range walls {
		if walls[idx].MaxZ == 0 && walls[idx].MinZ == 0 {
			walls[idx].MinZ = -PlayerRadius
			walls[idx].MaxZ = 128
		}
		w := walls[idx]
		startCol := clampInt(int(w.MinX/cellSize), 0, cols-1)
		endCol := clampInt(int(w.MaxX/cellSize), 0, cols-1)
		startRow := clampInt(int(w.MinY/cellSize), 0, rows-1)
		endRow := clampInt(int(w.MaxY/cellSize), 0, rows-1)

		for r := startRow; r <= endRow; r++ {
			for c := startCol; c <= endCol; c++ {
				cellIdx := r*cols + c
				grid[cellIdx] = append(grid[cellIdx], uint32(idx))
			}
		}
	}

	return &GameMap{
		Name:     name,
		Width:    width,
		Height:   height,
		Depth:    512,
		CellSize: cellSize,
		Cols:     cols,
		Rows:     rows,
		Walls:    walls,
		grid:     grid,
		TSpawns:  tSpawns,
		CTSpawns: ctSpawns,
	}
}

func (m *GameMap) QueryWallsInBounds(minX, minY, maxX, maxY float64, visitor func(w Wall) bool) {
	startCol := clampInt(int(minX/m.CellSize), 0, m.Cols-1)
	endCol := clampInt(int(maxX/m.CellSize), 0, m.Cols-1)
	startRow := clampInt(int(minY/m.CellSize), 0, m.Rows-1)
	endRow := clampInt(int(maxY/m.CellSize), 0, m.Rows-1)

	// Small stack-allocated bitset/seen array for deduplication across cell boundaries
	var seen [64]uint32
	seenCount := 0

	for r := startRow; r <= endRow; r++ {
		for c := startCol; c <= endCol; c++ {
			cell := m.grid[r*m.Cols+c]
			for _, wallIdx := range cell {
				alreadySeen := false
				for i := 0; i < seenCount; i++ {
					if seen[i] == wallIdx {
						alreadySeen = true
						break
					}
				}
				if alreadySeen {
					continue
				}
				if seenCount < len(seen) {
					seen[seenCount] = wallIdx
					seenCount++
				}
				if !visitor(m.Walls[wallIdx]) {
					return
				}
			}
		}
	}
}

func clampInt(v, minV, maxV int) int {
	if v < minV {
		return minV
	}
	if v > maxV {
		return maxV
	}
	return v
}

func (w Wall) Bounds() valueobject.AABB3D {
	return valueobject.AABB3D{Min: valueobject.Vec3{X: w.MinX, Y: w.MinY, Z: w.MinZ}, Max: valueobject.Vec3{X: w.MaxX, Y: w.MaxY, Z: w.MaxZ}}
}
