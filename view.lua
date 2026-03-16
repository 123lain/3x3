local View = {}
View.__index = View

function View:new()
    local obj = {}
    setmetatable(obj, self)
    return obj
end

function View:draw_grid(grid)
    local height = #grid
    local width = #grid[1]

    io.write("   ")

    for i = 0, width - 1 do
        io.write(i .. " ")
    end

    io.write("\n   " .. string.rep("- ", width) .. "\n")

    for y = 1, height do
        io.write(y - 1 .. "|" .. " ")
        for x = 1, width do
            io.write(grid[y][x].crystal_colour .. " ")
        end
        io.write("\n")
    end
    io.write("\n")
end

function View:output_status_message(status)
    io.write(status)
end

return View