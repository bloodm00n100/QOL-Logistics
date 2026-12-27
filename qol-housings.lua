local folder = "__qol-logistics__/graphics/buildings/"
local directions = {"north", "east", "south", "west"}
local opposite = {north = "south", east = "west", south = "north", west = "east"}
local belt_shift = 3 / 32
local belt_offsets = {north = {0, belt_shift}, east = {-belt_shift, 0},
  south = {0, -belt_shift}, west = {belt_shift, 0}}
local art_tiers = {["transport-belt"] = 1, ["fast-transport-belt"] = 2,
  ["express-transport-belt"] = 3, ["turbo-transport-belt"] = 4}
local function frames(source, scale)
  local result = {}
  for index, direction in ipairs(directions) do
    result[direction] = {filename = folder .. source .. ".png", width = 192, height = 192,
      x = 192 * (index - 1), scale = scale}
  end
  return result
end

local function replace_loader_housing(prototype, art, through)
  if through then
    for _, direction in ipairs(directions) do
      local frame = prototype.structure.direction_in[direction]
      if frame.layers then frame.layers[2] = art[direction] end
      prototype.structure.direction_out[opposite[direction]] = frame
    end
  else
    -- The housing opening faces the belt, opposite the loader structure's frame direction.
    local reversed = {}
    for _, direction in ipairs(directions) do
      local frame = art[opposite[direction]]
      frame.shift = belt_offsets[direction]
      reversed[direction] = frame
    end
    prototype.structure = {direction_in = reversed, direction_out = reversed}
  end
end

local function register_sprite(name, frame)
  local sprite = table.deepcopy(frame)
  sprite.type, sprite.name = "sprite", name
  data.raw.sprite[name] = sprite
end

local function replace_sorter_gate(prototype, art)
  replace_loader_housing(prototype, art, true)
  for _, direction in ipairs(directions) do
    local name = prototype.name .. "-housing-" .. direction
    if data.raw.sprite[name] then register_sprite(name, art[direction]) end
  end
end

local function replace_train_housing(prototype, art)
  for _, direction in ipairs(directions) do
    local layers = {}
    local vertical = direction == "north" or direction == "south"
    for offset = -2.5, 2.5 do
      local layer = table.deepcopy(art[opposite[direction]])
      layer.shift = vertical and {offset, 0} or {0, offset}
      layers[#layers + 1] = layer
    end
    prototype.picture[direction] = {layers = layers}
  end
end

return function(prototype, family, belt)
  local tier = art_tiers[belt]
  if not tier then return nil end
  local source = "qol-" .. family .. "-" .. tier
  local art = frames(source, family == "train" and 0.29 or 0.1875)
  local housing
  if family == "loader" then
    replace_loader_housing(prototype, art)
  elseif family == "diverter" then
    replace_loader_housing(prototype, art, true)
    local sprite = "qol-logistics-" .. source .. "-housing"
    register_sprite(sprite, art.north)
    housing = sprite
  elseif family == "sorter" then
    if prototype.type == "lane-splitter" then
      prototype.structure = art
      prototype.structure_patch = nil
    else
      replace_sorter_gate(prototype, art)
    end
  elseif family == "train" then
    replace_train_housing(prototype, art)
  end
  return folder .. source .. "-icon.png", housing
end
