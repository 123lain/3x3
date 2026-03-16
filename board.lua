local crystal_colours = { "A", "B", "C", "D", "E", "F"}
local crystal_types = { "normal" }

local function random_colour()
    return crystal_colours[math.random(#crystal_colours)]
end

-- detects matches in a line (vertical or horizontal)
local function detect_line_matches(length, get_colour_line)
    local remove_line = {}
    -- fill the line with falses
    for i = 1, length do
        remove_line[i] = false
    end

    local count = 1
    for i = 2, length do
        if get_colour_line(i) == get_colour_line(i - 1) then
            count = count + 1
        else
            if count >= 3 then
                for k = 0, count - 1 do
                    remove_line[i - 1 - k] = true
                end
            end
            count = 1
        end
    end

    -- same check but for the end of the line
    if count >= 3 then
        for k = 0, count - 1 do
            remove_line[length - k] = true
        end
    end
    
    return remove_line
end

local Crystal = {}
Crystal.__index = Crystal

function Crystal:new(crystal_colour, crystal_type, crystal_position)
    local obj = {
        crystal_colour = crystal_colour,
        crystal_type = crystal_type,
        crystal_position = crystal_position -- in case it's needed later
    }
    setmetatable(obj, self)
    return obj
end

local Board = {}
Board.__index = Board

function Board:new()
    local obj = {
        width = 10,
        height = 10,
        grid = {}
    }
    setmetatable(obj, self)
    obj:mix() -- initialize the grid and immediately check for matches and possible moves
    return obj
end

-- fill the board with crystals
function Board:init()
    for y = 1, self.height do
        self.grid[y] = {}
        for x = 1, self.width do
            self.grid[y][x] = Crystal:new(random_colour(), crystal_types[1])
        end
    end
end

function Board:tick()
    local found, remove_board = self:detect_matches()
    if found then
        self:delete_matches(remove_board)
        self:drop_crystals()
        self:add_crystals()
        return true
    end
    
    local possible_moves = self:find_possible_moves()
    if #possible_moves == 0 then
        self:mix()
        return true
    end
    
    return false
end

-- makes the move if its possible and returns true, returns false if it's not; also a status message
function Board:move(x, y, direction)
    x, y = x + 1, y + 1 -- visually the board is 0 - 9 so need to increment values by 1
    local directions = {
        ["l"] = {dx = -1, dy = 0},
        ["r"] = {dx = 1, dy = 0},
        ["u"] = {dx = 0, dy = -1},
        ["d"] = {dx = 0, dy = 1},
    }

    local move_direction = directions[direction]

    local nx = x + move_direction.dx
    local ny = y + move_direction.dy

    if nx < 1 or nx > self.width or ny < 1 or ny > self.height then
        return false, "OUT_OF_BOUNDS"
    end

    self.grid[y][x], self.grid[ny][nx] = self.grid[ny][nx], self.grid[y][x]

    local found, _ = self:detect_matches()
    if not found then
        -- returns crystals back since there is no match
        self.grid[y][x], self.grid[ny][nx] = self.grid[ny][nx], self.grid[y][x]
        return false, "NO_MATCH"
    end

    return true, "SUCCESS"
end

-- check for matches and no possible moves and mix if found
function Board:mix()
    repeat
        self:init()
        local found, _ = self:detect_matches()
        local possible_moves = self:find_possible_moves()
    until not found and #possible_moves > 0
end

-- return the grid 
function Board:dump()
    return self.grid
end

-------------------------- Helper functions 

-- get the color of crystal on position [x, y]
function Board:get_colour(x,y)
    if not self.grid[y] or not self.grid[y][x] then
        return nil
    end

    return self.grid[y][x].crystal_colour
end

-- add crystals to empty spaces
function Board:add_crystals()
    for y = 1, self.height do
        for x = 1, self.width do
            if not self.grid[y][x] then
                self.grid[y][x] = Crystal:new(random_colour(), crystal_types[1], {x = x, y = y})
            end
        end
    end
end

function Board:detect_matches()
    -- table with equivalent dimensions to the self.grid but with booleans assigned, value of (x, y) is true if a match was found
    local remove = {}
    local found_matches = false

    -- fill the table with falses
    for y = 1, self.height do
        remove[y] = {}
        for x = 1, self.width do
            remove[y][x] = false
        end
    end

    -- horizontal detection
    for y = 1, self.height do
        local remove_in_line = detect_line_matches(self.width, function(x) return self:get_colour(x, y) end)
        for x = 1, self.width do
            if remove_in_line[x] then
                remove[y][x] = true
                found_matches = true
            end
        end
    end

    -- vertical detection
    for x = 1, self.width do
        local remove_in_line = detect_line_matches(self.height, function(y) return self:get_colour(x, y) end)
        for y = 1, self.height do
            if remove_in_line[y] then
                remove[y][x] = true
                found_matches = true
            end
        end
    end

    return found_matches, remove
end

function Board:delete_matches(remove_board)
    for y = 1, self.height do
        for x = 1, self.width do
            if remove_board[y][x] then
                self.grid[y][x] = nil
            end
        end
    end
end

-- crystals drop to empty spaces below them. starting from the bottom
function Board:drop_crystals()
    for x = 1, self.width do
        for y = self.height, 2, -1 do
            if not self.grid[y][x] then
                for k = y - 1, 1, -1 do
                    if self.grid[k][x] then
                        self.grid[y][x] = self.grid[k][x]
                        self.grid[k][x] = nil
                        break
                    end
                end
            end
        end
    end
end

function Board:find_possible_moves()
    local moves = {}
    local directions = { {dx = 1, dy = 0}, {dx = 0, dy = 1} } -- only check for right and down since left and up is unnecessary

    for y = 1, self.height do
        for x = 1, self.width do
            for _, dir in ipairs(directions) do
                local nx, ny = x + dir.dx, y + dir.dy
                
                -- check if there is a neighbouring crystal
                if nx <= self.width and ny <= self.height then
                    -- swap crystals
                    self.grid[y][x], self.grid[ny][nx] = self.grid[ny][nx], self.grid[y][x]

                    local found, _ = self:detect_matches()
                    if found then
                        table.insert(moves, {x1 = x, y1 = y, x2 = nx, y2 = ny})
                    end

                    -- return to the same place
                    self.grid[y][x], self.grid[ny][nx] = self.grid[ny][nx], self.grid[y][x]
                end
            end
        end
    end
    return moves
end
return Board