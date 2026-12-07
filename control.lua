-- control.lua

local mod_gui = require('__core__/lualib/mod-gui')

-- Initialize storage table for persistent state tracking and per-entity records
local function init_storage()
    storage.scores = storage.scores or {
        resources_depleted = 0,
        rockets_launched = 0,
        entities_built = 0,
        entities_mined = 0,
        enemies_killed = 0,
    }
    storage.details = storage.details or {
        resources_depleted = {}, -- name -> count
        entities_built = {}, -- name -> count
        entities_mined = {}, -- name -> count
    }
end

-- Helper to format numbers with dots (e.g., 1.000.000, 23.847.622)
local function format_number(amount)
    local formatted = tostring(amount)
    while true do
        local k
        formatted, k = string.gsub(formatted, '^(-?%d+)(%d%d%d)', '%1.%2')
        if k == 0 then
            break
        end
    end
    return formatted
end

-- Helper to generate a multi-line tooltip string sorted in descending order (capped at top 40)
local function get_sorted_tooltip(title, detail_table)
    local lines = { title }

    -- Convert table to a sortable array of pairs
    local sorted = {}
    for name, count in pairs(detail_table) do
        table.insert(sorted, { name = name, count = count })
    end

    -- Sort in descending order by count, then alphabetically by name as fallback
    table.sort(sorted, function(a, b)
        if a.count == b.count then
            return a.name < b.name
        end
        return a.count > b.count
    end)

    -- Cap to top 40 items
    local limit = math.min(#sorted, 40)
    for i = 1, limit do
        local entry = sorted[i]
        table.insert(lines, string.format('[img=entity/%s] %s', entry.name, format_number(entry.count)))
    end

    return table.concat(lines, '\n')
end

-- Score elements definitions (Sprite / Icon paths and base tooltips)
local function get_score_definitions()
    return {
        { id = 'resources_depleted', icon = 'entity/iron-ore', tooltip = get_sorted_tooltip('Resources Depleted', storage.details.resources_depleted) },
        { id = 'rockets_launched', icon = 'item/rocket-silo', tooltip = 'Rockets Launched' },
        { id = 'entities_built', icon = 'item/assembling-machine-2', tooltip = get_sorted_tooltip('Entities Built', storage.details.entities_built) },
        { id = 'entities_mined', icon = 'technology/steel-axe', tooltip = get_sorted_tooltip('Entities Mined', storage.details.entities_mined) },
        { id = 'enemies_killed', icon = 'entity/big-biter', tooltip = 'Enemies Killed' },
    }
end

--------------------------------------------------------------------------------
-- GUI Functions
--------------------------------------------------------------------------------

-- Helper function to ensure mod guis are always last on top element
local function ensure_last(player)
    local top_flow = mod_gui.get_button_flow(player)
    local target = #top_flow.children

    for _, gui_name in pairs({ 'scoreboard_frame', 'score_toggle_button' }) do
        local element = top_flow[gui_name]
        if element then
            for i = element.get_index_in_parent(), target - 1 do
                top_flow.swap_children(i, i + 1)
            end
            target = target - 1
        end
    end
end

-- Helper to create or get the toggle button in mod-gui
local function create_toggle_button(player)
    local button_flow = mod_gui.get_button_flow(player)
    if not button_flow.score_toggle_button then
        button_flow.add {
            type = 'sprite-button',
            name = 'score_toggle_button',
            sprite = 'achievement/there-is-no-spoon',
            tooltip = 'Toggle Scoreboard',
            style = mod_gui.button_style,
        }
    end
    ensure_last(player)
end

-- Builds or updates the scoreboard row flow inside mod_gui.get_button_flow
local function update_scoreboard_gui(player)
    local top_flow = mod_gui.get_button_flow(player)
    local scoreboard = top_flow.scoreboard_frame

    if not scoreboard then
        return
    end

    local table_element = scoreboard.score_table
    if not table_element then
        return
    end

    local score_defs = get_score_definitions()

    -- Update count values and tooltips
    for _, def in ipairs(score_defs) do
        local count = storage.scores[def.id] or 0
        local val_label = table_element[def.id .. '_val']
        if val_label then
            val_label.caption = format_number(count)
            val_label.tooltip = def.tooltip
        end
        local icon_sprite = table_element[def.id .. '_icon']
        if icon_sprite then
            icon_sprite.tooltip = def.tooltip
        end
    end
end

-- Toggles the presentation frame of the scoreboard and ensures it's the last element
local function toggle_scoreboard(player)
    local top_flow = mod_gui.get_button_flow(player)
    local scoreboard = top_flow.scoreboard_frame

    if scoreboard then
        scoreboard.destroy()
    else
        scoreboard = top_flow.add {
            type = 'frame',
            name = 'scoreboard_frame',
            direction = 'horizontal',
            style = 'subheader_frame',
        }

        scoreboard.style.height = 40

        local table_element = scoreboard.add {
            type = 'table',
            name = 'score_table',
            column_count = #get_score_definitions() * 2,
            style = 'slot_table',
        }
        table_element.style.horizontal_spacing = 8
        table_element.style.vertical_align = 'center'
        

        local score_defs = get_score_definitions()
        for _, def in ipairs(score_defs) do
            -- Icon
            local sprite = table_element.add {
                type = 'sprite',
                name = def.id .. '_icon',
                sprite = def.icon,
                tooltip = def.tooltip,
            }
            sprite.style.size = 32
            sprite.style.stretch_image_to_widget_size = true
            -- Count Label with custom number formatting
            local label = table_element.add {
                type = 'label',
                name = def.id .. '_val',
                caption = format_number(storage.scores[def.id] or 0),
                tooltip = def.tooltip,
            }
            label.style.font = 'default-bold'
        end
    end
    ensure_last(player)
end

-- Broadcast updates to all connected players
local function refresh_all_scoreboards()
    for _, player in pairs(game.connected_players) do
        update_scoreboard_gui(player)
    end
end

--------------------------------------------------------------------------------
-- Event Handlers
--------------------------------------------------------------------------------

local handlers = {}

function handlers.on_init()
    init_storage()
    for _, player in pairs(game.players) do
        create_toggle_button(player)
    end
end

function handlers.on_configuration_changed()
    init_storage()
    for _, player in pairs(game.players) do
        ensure_last(player)
    end
end

function handlers.on_player_created(event)
    local player = game.get_player(event.player_index)
    if player then
        create_toggle_button(player)
    end
end

function handlers.on_gui_click(event)
    if not (event.element and event.element.valid) then
        return
    end
    if event.element.name == 'score_toggle_button' then
        local player = game.get_player(event.player_index)
        if player then
            toggle_scoreboard(player)
        end
    end
end

-- Track 1: Resources Depleted
function handlers.on_resource_depleted(event)
    local entity = event.entity
    if not (entity and entity.valid) then
        return
    end

    local name = entity.name
    storage.scores.resources_depleted = storage.scores.resources_depleted + 1
    storage.details.resources_depleted[name] = (storage.details.resources_depleted[name] or 0) + 1
    refresh_all_scoreboards()
end

-- Track 2: Rockets Launched
function handlers.on_rocket_launched(event)
    storage.scores.rockets_launched = storage.scores.rockets_launched + 1
    refresh_all_scoreboards()
end

-- Track 3: Entities Built (Player & Bots) - Ignoring entity-ghosts
function handlers.on_built_entity(event)
    local entity = event.created_entity or event.entity
    if not (entity and entity.valid) then
        return
    end
    if entity.type == 'entity-ghost' then
        return
    end

    local name = entity.name
    storage.scores.entities_built = storage.scores.entities_built + 1
    storage.details.entities_built[name] = (storage.details.entities_built[name] or 0) + 1
    refresh_all_scoreboards()
end

function handlers.on_robot_built_entity(event)
    local entity = event.created_entity or event.entity
    if not (entity and entity.valid) then
        return
    end
    if entity.type == 'entity-ghost' then
        return
    end

    local name = entity.name
    storage.scores.entities_built = storage.scores.entities_built + 1
    storage.details.entities_built[name] = (storage.details.entities_built[name] or 0) + 1
    refresh_all_scoreboards()
end

function handlers.script_raised_built(event)
    local entity = event.entity
    if not (entity and entity.valid) then
        return
    end
    if entity.type == 'entity-ghost' then
        return
    end

    local name = entity.name
    storage.scores.entities_built = storage.scores.entities_built + 1
    storage.details.entities_built[name] = (storage.details.entities_built[name] or 0) + 1
    refresh_all_scoreboards()
end

function handlers.script_raised_revive(event)
    local entity = event.entity
    if not (entity and entity.valid) then
        return
    end
    if entity.type == 'entity-ghost' then
        return
    end

    local name = entity.name
    storage.scores.entities_built = storage.scores.entities_built + 1
    storage.details.entities_built[name] = (storage.details.entities_built[name] or 0) + 1
    refresh_all_scoreboards()
end

-- Track 4: Entities Mined / Destroyed - Ignoring entity-ghosts
function handlers.on_entity_mined(event)
    local entity = event.entity
    if not (entity and entity.valid) then
        return
    end
    if entity.type == 'entity-ghost' then
        return
    end

    local name = entity.name
    storage.scores.entities_mined = storage.scores.entities_mined + 1
    storage.details.entities_mined[name] = (storage.details.entities_mined[name] or 0) + 1
    refresh_all_scoreboards()
end

-- Track 5: Enemies Killed (unit or unit-spawner)
function handlers.on_entity_died(event)
    local entity = event.entity
    if entity and entity.valid then
        if entity.type == 'unit' or entity.type == 'unit-spawner' then
            storage.scores.enemies_killed = storage.scores.enemies_killed + 1
            refresh_all_scoreboards()
        end
    end
end

--------------------------------------------------------------------------------
-- Core Event Registration Loop
--------------------------------------------------------------------------------

script.on_init(handlers.on_init)
script.on_configuration_changed(handlers.on_configuration_changed)

script.on_event(defines.events.on_player_created, handlers.on_player_created)
script.on_event(defines.events.on_gui_click, handlers.on_gui_click)
script.on_event(defines.events.on_resource_depleted, handlers.on_resource_depleted)
script.on_event(defines.events.on_rocket_launched, handlers.on_rocket_launched)
script.on_event(defines.events.on_built_entity, handlers.on_built_entity)
script.on_event(defines.events.on_robot_built_entity, handlers.on_robot_built_entity)
script.on_event(defines.events.script_raised_built, handlers.script_raised_built)
script.on_event(defines.events.script_raised_revive, handlers.script_raised_revive)
script.on_event(defines.events.on_player_mined_entity, handlers.on_entity_mined)
script.on_event(defines.events.on_robot_mined_entity, handlers.on_entity_mined)
script.on_event(defines.events.on_entity_died, handlers.on_entity_died)
