math.randomseed(os.time())

local Board = require("board")
local View = require("view")

local status_messages = {
    OUT_OF_BOUNDS = "Error! Out of bounds\n\n",
    NO_MATCH = "Error! No match found after move\n\n",
    WRONG_COORDS = "Error! Wrong coordinates\n\n",
    WRONG_COMMAND = "Error! Wrong command. Example: m 3 0 r (l, u, d)\n\n",
    SUCCESS = "Successful move!\n\n",
    EXIT = "Exiting..."
}

local board = Board:new()

local view = View:new()
view:draw_grid(board:dump())

while true do
    local valid_input = false
    local valid_directions = {
        l = true,
        r = true,
        u = true,
        d = true
    }

    while not valid_input do
        local user_move = io.read()

        if user_move == "q" then
            view:output_status_message(status_messages.EXIT)
            os.exit()
        end

        local user_command, x, y, dir = user_move:match("(%w)%s+(%d+)%s+(%d+)%s+(%w)")

        if user_command == "m" and x and y and valid_directions[dir] then
            x, y = tonumber(x), tonumber(y)
            if (x < 0 or x > board.width - 1) or (y < 0 or y > board.height - 1) then 
                view:output_status_message(status_messages.WRONG_COORDS)
                view:draw_grid(board:dump())
                break
            else
                local move_successfull, status = board:move(x, y, dir) 
                view:output_status_message(status_messages[status])

                if move_successfull then -- checking if the move was actually made
                    while board:tick() do
                        view:draw_grid(board:dump())
                    end
                    valid_input = true
                else -- if not just show the grid again
                    view:draw_grid(board:dump())
                end
            end
        else
            view:output_status_message(status_messages.WRONG_COMMAND)
            view:draw_grid(board:dump())
        end
    end
end