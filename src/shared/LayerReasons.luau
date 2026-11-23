--!nonstrict
-- The reason each layered part of the drawn table art carries as its IntendedOverlap mark (card e5454e, verifier V6). A key, a plaque, a
-- ring or a prop is built from rectangles laid over each other on purpose: a base under a face, a lip round a body, a gloss on a lit edge.
-- The overlap audit reads the mark; a part with no reason is a real finding, so a new part name needs a line here and the layerreasons
-- spec fails until it has one. Pure data: Lune tests it, client/TableArt reads it.

local LayerReasons = {}

LayerReasons.Reasons = {
	Block = "table art: a rectangle laid over the part of the same object under it",
	Base = "key or plaque base: it peeks out below its face by design",
	Face = "key face: the lit cap lies over its base by design",
	Body = "key or plaque body: it lies inside its lip by design",
	Lip = "lit lip: a rim laid round or along the edge of its body",
	Gloss = "gloss line along the lit edge of its body",
	Shade = "shade along the shaded edge of its body",
	Shadow = "shadow along the edge of its well",
	Bulb = "marquee bulb on the edge of its plate or ring",
	Fill = "ring fill: it lies inside the ring's bulb frame",
	Pixel = "glyph pixel on the key's body",
	Sand = "hourglass row: the rows of one shape touch and overlap",
	Disc = "disc: its darker twin and its shine are layered by design",
	Shine = "highlight on its disc",
	Well = "well: a dark pocket set into the felt",
	WellShadow = "shadow along the top and left of its well",
	WellLip = "lit lip along the bottom and right of its well",
	Bowl = "dish bowl: two bars make its stepped corners",
	BowlWell = "dish well: two bars make its stepped corners",
	Die = "die: its Steel shade and its Paper face are layered by design",
	DieShade = "shade along the bottom and right of its die",
	Pip = "pip on the face of its die",
	Rim = "pit rim: it shows round the edge of the well",
}

-- The part name without a trailing number ("Bulb12" is a Bulb).
function LayerReasons.baseName(name: string): string
	return (string.gsub(name, "%d+$", ""))
end

-- The reason for a part, or nil when it has none (the spec treats that as a defect).
function LayerReasons.reasonFor(name: string): string?
	return LayerReasons.Reasons[LayerReasons.baseName(name)]
end

return LayerReasons
