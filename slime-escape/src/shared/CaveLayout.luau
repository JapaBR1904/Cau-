--!strict
-- A caverna é uma grade de texto. Isso permite testar o mapa (caminhos, becos sem saída) e
-- resolver rota e linha de visão do monstro sem depender de física.
--
-- '#' parede | '.' chão | '1' '2' '3' cristal por raridade | 'M' monstro | 'P' patrulha
-- 'S' slime | 'E' entrada. A última linha encosta na área segura (z = 0); subir = mais fundo (-z).

local CaveLayout = {}

export type Cell = { col: number, row: number }

local ROWS = {
	"###############",
	"#3.3#..S..#3.3#",
	"#...3.3.3.3...#",
	"#.#.##.#.##.#.#",
	"#3..P..M..P..3#",
	"#.##.##.##.##.#",
	"#2.2..2.2..2.2#",
	"##.##.#.#.##.##",
	"#2..P..2..P..2#",
	"#.##.##.##.##.#",
	"#2.1..1.1..1.2#",
	"##.##.#.#.##.##",
	"#1..1.....1..1#",
	"#..1.......1..#",
	"######EEE######",
}

CaveLayout.Rows = ROWS
CaveLayout.CellSize = 16
CaveLayout.WallHeight = 24
CaveLayout.Width = #ROWS[1]
CaveLayout.Height = #ROWS

local SIZE = CaveLayout.CellSize

-- Área segura: retângulo na frente da caverna.
CaveLayout.Hub = { HalfWidth = 60, MinZ = 0, MaxZ = 100, SafeMinZ = 6 }

function CaveLayout.symbol(col: number, row: number): string
	if row < 1 or row > CaveLayout.Height or col < 1 or col > CaveLayout.Width then
		return "#"
	end
	return string.sub(ROWS[row], col, col)
end

function CaveLayout.isFloor(col: number, row: number): boolean
	return CaveLayout.symbol(col, row) ~= "#"
end

function CaveLayout.toWorld(col: number, row: number): (number, number)
	return (col - (CaveLayout.Width + 1) / 2) * SIZE, -(CaveLayout.Height - row + 0.5) * SIZE
end

function CaveLayout.toCell(x: number, z: number): Cell
	return {
		col = math.floor(x / SIZE + CaveLayout.Width / 2) + 1,
		row = CaveLayout.Height + math.floor(z / SIZE) + 1,
	}
end

function CaveLayout.isFloorAt(x: number, z: number): boolean
	local cell = CaveLayout.toCell(x, z)
	return CaveLayout.isFloor(cell.col, cell.row)
end

function CaveLayout.isInCave(x: number, z: number): boolean
	return z < 0 and CaveLayout.isFloorAt(x, z)
end

function CaveLayout.isInSafeZone(x: number, z: number): boolean
	local hub = CaveLayout.Hub
	return math.abs(x) <= hub.HalfWidth and z >= hub.SafeMinZ and z <= hub.MaxZ
end

-- Posição alcançável jogando normalmente? `margin` tolera o corpo encostado na parede.
function CaveLayout.isPlayable(x: number, y: number, z: number, margin: number): boolean
	if x ~= x or y ~= y or z ~= z then
		return false -- NaN enviado por exploit
	end
	local hub = CaveLayout.Hub
	if z >= 0 then
		return math.abs(x) <= hub.HalfWidth + margin and z <= hub.MaxZ + margin
	end
	if y > CaveLayout.WallHeight then
		return false
	end
	return CaveLayout.isFloorAt(x, z)
		or CaveLayout.isFloorAt(x + margin, z)
		or CaveLayout.isFloorAt(x - margin, z)
		or CaveLayout.isFloorAt(x, z + margin)
		or CaveLayout.isFloorAt(x, z - margin)
end

-- Linha de visão por amostragem na grade. Passo de 2 studs; paredes têm 16 de espessura.
function CaveLayout.hasLineOfSight(x0: number, z0: number, x1: number, z1: number): boolean
	local dx, dz = x1 - x0, z1 - z0
	local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz) / 2))
	for i = 0, steps do
		local t = i / steps
		local x, z = x0 + dx * t, z0 + dz * t
		if z < 0 and not CaveLayout.isFloorAt(x, z) then
			return false
		end
	end
	return true
end

local NEIGHBORS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

-- Busca em largura; devolve as células da origem ao destino, ou nil se não houver caminho.
function CaveLayout.findPath(from: Cell, to: Cell): { Cell }?
	if not CaveLayout.isFloor(from.col, from.row) or not CaveLayout.isFloor(to.col, to.row) then
		return nil
	end
	local width = CaveLayout.Width
	local function key(cell: Cell): number
		return (cell.row - 1) * width + cell.col
	end
	-- Parte do destino: ao chegar na origem, `cameFrom` já aponta o caminho na ordem certa.
	local cameFrom: { [number]: Cell } = { [key(to)] = to }
	local queue = { to }
	local head = 1
	while head <= #queue do
		local current = queue[head]
		head += 1
		if current.col == from.col and current.row == from.row then
			local path = { current }
			while current.col ~= to.col or current.row ~= to.row do
				current = cameFrom[key(current)]
				table.insert(path, current)
			end
			return path
		end
		for _, offset in NEIGHBORS do
			local nextCell = { col = current.col + offset[1], row = current.row + offset[2] }
			if CaveLayout.isFloor(nextCell.col, nextCell.row) and not cameFrom[key(nextCell)] then
				cameFrom[key(nextCell)] = current
				table.insert(queue, nextCell)
			end
		end
	end
	return nil
end

-- Distância mínima aproximada andando entre dois pontos; infinita se não houver caminho.
function CaveLayout.walkingDistance(x0: number, z0: number, x1: number, z1: number): number
	if CaveLayout.hasLineOfSight(x0, z0, x1, z1) then
		return 0 -- a linha reta basta
	end
	-- A área segura fica fora da grade: conta a partir da coluna de entrada mais próxima.
	local function cellFor(x: number, z: number): Cell
		if z < 0 then
			return CaveLayout.toCell(x, z)
		end
		return CaveLayout.toCell(math.clamp(x, -SIZE, SIZE), -SIZE / 2)
	end
	local path = CaveLayout.findPath(cellFor(x0, z0), cellFor(x1, z1))
	if not path then
		return math.huge
	end
	-- Desconta as pontas (posição livre dentro da célula) e os cantos cortados na diagonal.
	return math.max(0, #path - 2) * SIZE * 0.7
end

-- Próximo ponto para andar de (x, z) até o alvo sem raspar nas quinas:
-- mesma célula ou vizinha direta = vai reto; senão, centro da próxima célula.
function CaveLayout.nextStep(x: number, z: number, targetX: number, targetZ: number): (number?, number?)
	local path = CaveLayout.findPath(CaveLayout.toCell(x, z), CaveLayout.toCell(targetX, targetZ))
	if not path then
		return nil, nil
	end
	if #path <= 2 then
		return targetX, targetZ
	end
	return CaveLayout.toWorld(path[2].col, path[2].row)
end

function CaveLayout.findAll(symbols: string): { { symbol: string, x: number, z: number } }
	local found = {}
	for row = 1, CaveLayout.Height do
		for col = 1, CaveLayout.Width do
			local symbol = CaveLayout.symbol(col, row)
			if string.find(symbols, symbol, 1, true) then
				local x, z = CaveLayout.toWorld(col, row)
				table.insert(found, { symbol = symbol, x = x, z = z })
			end
		end
	end
	return found
end

return CaveLayout
