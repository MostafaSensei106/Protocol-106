package maploader

import (
	"encoding/json"
	"fmt"
	"io/fs"

	"app/game/domain/entity"
	"app/game/domain/valueobject"
)

type TiledMapJSON struct {
	Width      int          `json:"width"`
	Height     int          `json:"height"`
	TileWidth  int          `json:"tilewidth"`
	TileHeight int          `json:"tileheight"`
	Layers     []TiledLayer `json:"layers"`
}

type TiledLayer struct {
	Name    string        `json:"name"`
	Type    string        `json:"type"`
	Objects []TiledObject `json:"objects"`
}

type TiledObject struct {
	ID         uint32          `json:"id"`
	Name       string          `json:"name"`
	Type       string          `json:"type"`
	X          float64         `json:"x"`
	Y          float64         `json:"y"`
	Z          float64         `json:"z"`
	Depth      float64         `json:"depth"`
	Width      float64         `json:"width"`
	Height     float64         `json:"height"`
	Properties []TiledProperty `json:"properties"`
}

type TiledProperty struct {
	Name  string `json:"name"`
	Type  string `json:"type"`
	Value any    `json:"value"`
}

type EmbeddedMapLoader struct {
	fsys fs.FS
}

func NewEmbeddedMapLoader(fsys fs.FS) *EmbeddedMapLoader {
	return &EmbeddedMapLoader{fsys: fsys}
}

func (l *EmbeddedMapLoader) AvailableMaps() []string {
	return []string{"de_dust2", "training"}
}

func (l *EmbeddedMapLoader) LoadMap(mapName string) (*entity.GameMap, error) {
	if l.fsys != nil {
		data, err := fs.ReadFile(l.fsys, fmt.Sprintf("maps/%s.tmj", mapName))
		if err == nil {
			return parseTiledJSON(mapName, data)
		}
	}

	// Fallback to built-in programmatic de_dust2 layout so server runs out-of-the-box
	if mapName == "training" {
		return buildTraining(), nil
	}
	if mapName == "de_dust2" {
		return buildBuiltinDust2(), nil
	}
	return nil, fmt.Errorf("map %q not found", mapName)
}

func parseTiledJSON(name string, raw []byte) (*entity.GameMap, error) {
	var tm TiledMapJSON
	if err := json.Unmarshal(raw, &tm); err != nil {
		return nil, err
	}

	worldW := float64(tm.Width * tm.TileWidth)
	worldH := float64(tm.Height * tm.TileHeight)

	var walls []entity.Wall
	var tSpawns, ctSpawns []valueobject.Vec3
	var siteA, siteB, buyT, buyCT entity.AABBZone

	for _, layer := range tm.Layers {
		if layer.Type != "objectgroup" {
			continue
		}
		for _, obj := range layer.Objects {
			if obj.Depth == 0 {
				obj.Depth = 128
			}
			switch obj.Type {
			case "wall":
				mat := entity.MaterialConcrete
				thickness := 24.0
				blocksLOS := true
				for _, prop := range obj.Properties {
					if prop.Name == "material" {
						if s, ok := prop.Value.(string); ok && s == "wood" {
							mat = entity.MaterialWood
							thickness = 12.0
						}
					}
					if prop.Name == "thickness" {
						if f, ok := prop.Value.(float64); ok {
							thickness = f
						}
					}
				}
				walls = append(walls, entity.Wall{
					ID:   obj.ID,
					MinX: obj.X,
					MinY: obj.Y,
					MinZ: obj.Z, MaxZ: obj.Z + obj.Depth,
					MaxX:      obj.X + obj.Width,
					MaxY:      obj.Y + obj.Height,
					Material:  mat,
					Thickness: thickness,
					BlocksLOS: blocksLOS,
				})
			case "t_spawn":
				tSpawns = append(tSpawns, valueobject.Vec3{X: obj.X, Y: obj.Y, Z: obj.Z})
			case "ct_spawn":
				ctSpawns = append(ctSpawns, valueobject.Vec3{X: obj.X, Y: obj.Y, Z: obj.Z})
			case "bombsite_a":
				siteA = entity.AABBZone{MinX: obj.X, MinY: obj.Y, MaxX: obj.X + obj.Width, MaxY: obj.Y + obj.Height, MinZ: obj.Z, MaxZ: obj.Z + obj.Depth}
			case "bombsite_b":
				siteB = entity.AABBZone{MinX: obj.X, MinY: obj.Y, MaxX: obj.X + obj.Width, MaxY: obj.Y + obj.Height, MinZ: obj.Z, MaxZ: obj.Z + obj.Depth}
			case "buyzone_t":
				buyT = entity.AABBZone{MinX: obj.X, MinY: obj.Y, MaxX: obj.X + obj.Width, MaxY: obj.Y + obj.Height, MinZ: obj.Z, MaxZ: obj.Z + obj.Depth}
			case "buyzone_ct":
				buyCT = entity.AABBZone{MinX: obj.X, MinY: obj.Y, MaxX: obj.X + obj.Width, MaxY: obj.Y + obj.Height, MinZ: obj.Z, MaxZ: obj.Z + obj.Depth}
			}
		}
	}

	gm := entity.NewGameMap(name, worldW, worldH, 128.0, walls, tSpawns, ctSpawns)
	gm.BombSiteA = siteA
	gm.BombSiteB = siteB
	gm.BuyZoneT = buyT
	gm.BuyZoneCT = buyCT
	return gm, nil
}

func buildBuiltinDust2() *entity.GameMap {
	const W, H = 2048.0, 2048.0
	walls := []entity.Wall{
		// Outer perimeter walls (Solid)
		{ID: 1, MinX: 0, MinY: 0, MaxX: W, MaxY: 32, Material: entity.MaterialSolid, BlocksLOS: true},
		{ID: 2, MinX: 0, MinY: H - 32, MaxX: W, MaxY: H, Material: entity.MaterialSolid, BlocksLOS: true},
		{ID: 3, MinX: 0, MinY: 0, MaxX: 32, MaxY: H, Material: entity.MaterialSolid, BlocksLOS: true},
		{ID: 4, MinX: W - 32, MinY: 0, MaxX: W, MaxY: H, Material: entity.MaterialSolid, BlocksLOS: true},

		// Long A divider & Double Doors structure
		{ID: 5, MinX: 1450, MinY: 450, MaxX: 1520, MaxY: 1450, Material: entity.MaterialConcrete, Thickness: 40, BlocksLOS: true},
		{ID: 6, MinX: 1520, MinY: 1380, MaxX: 1750, MaxY: 1420, Material: entity.MaterialWood, Thickness: 14, BlocksLOS: true}, // Long Doors (Wallbangable!)
		{ID: 7, MinX: 1850, MinY: 1380, MaxX: 2016, MaxY: 1420, Material: entity.MaterialWood, Thickness: 14, BlocksLOS: true},

		// Mid & Catwalk (Short A) blocks
		{ID: 8, MinX: 750, MinY: 500, MaxX: 1150, MaxY: 1250, Material: entity.MaterialConcrete, Thickness: 50, BlocksLOS: true},
		{ID: 9, MinX: 920, MinY: 340, MaxX: 1080, MaxY: 370, Material: entity.MaterialWood, Thickness: 12, BlocksLOS: true}, // Mid Doors (AWP Wallbang!)

		// B Tunnels & B Site cover
		{ID: 10, MinX: 320, MinY: 450, MaxX: 480, MaxY: 1500, Material: entity.MaterialConcrete, Thickness: 45, BlocksLOS: true},
		{ID: 11, MinX: 140, MinY: 260, MaxX: 240, MaxY: 360, Material: entity.MaterialWood, Thickness: 16, BlocksLOS: true},   // B Site Box
		{ID: 12, MinX: 1650, MinY: 240, MaxX: 1750, MaxY: 340, Material: entity.MaterialWood, Thickness: 16, BlocksLOS: true}, // A Site Box
	}

	tSpawns := []valueobject.Vec3{
		{X: 900, Y: 1850}, {X: 960, Y: 1850}, {X: 1020, Y: 1850}, {X: 930, Y: 1910}, {X: 990, Y: 1910},
	}
	ctSpawns := []valueobject.Vec3{
		{X: 1150, Y: 180}, {X: 1210, Y: 180}, {X: 1270, Y: 180}, {X: 1180, Y: 240}, {X: 1240, Y: 240},
	}

	gm := entity.NewGameMap("de_dust2", W, H, 128.0, walls, tSpawns, ctSpawns)
	gm.BombSiteA = entity.AABBZone{MinX: 1550, MinY: 120, MaxX: 1950, MaxY: 420}
	gm.BombSiteB = entity.AABBZone{MinX: 80, MinY: 120, MaxX: 420, MaxY: 420}
	gm.BuyZoneT = entity.AABBZone{MinX: 800, MinY: 1750, MaxX: 1150, MaxY: 1980}
	gm.BuyZoneCT = entity.AABBZone{MinX: 1080, MinY: 100, MaxX: 1400, MaxY: 320}
	return gm
}

func buildTraining() *entity.GameMap {
	walls := []entity.Wall{
		{ID: 1, MinX: 0, MinY: 0, MaxX: 1536, MaxY: 32, BlocksLOS: true},
		{ID: 2, MinX: 0, MinY: 992, MaxX: 1536, MaxY: 1024, BlocksLOS: true},
		{ID: 3, MinX: 0, MinY: 0, MaxX: 32, MaxY: 1024, BlocksLOS: true},
		{ID: 4, MinX: 1504, MinY: 0, MaxX: 1536, MaxY: 1024, BlocksLOS: true},
		{ID: 5, MinX: 800, MinY: 80, MaxX: 832, MaxY: 320, Material: entity.MaterialConcrete, Thickness: 48, BlocksLOS: true},
		{ID: 6, MinX: 800, MinY: 704, MaxX: 832, MaxY: 944, Material: entity.MaterialWood, Thickness: 12, BlocksLOS: true},
	}
	m := entity.NewGameMap("training", 1536, 1024, 64, walls, []valueobject.Vec3{{X: 128, Y: 512}, {X: 128, Y: 580}, {X: 128, Y: 440}, {X: 128, Y: 648}}, []valueobject.Vec3{{X: 600, Y: 512}, {X: 1000, Y: 440}, {X: 1320, Y: 580}})
	m.BuyZoneT = entity.AABBZone{MinX: 32, MinY: 32, MaxX: 400, MaxY: 992}
	return m
}
