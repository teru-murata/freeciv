-- Freeciv - Copyright (C) 2007 - The Freeciv Project
--   This program is free software; you can redistribute it and/or modify
--   it under the terms of the GNU General Public License as published by
--   the Free Software Foundation; either version 2, or (at your option)
--   any later version.
--
--   This program is distributed in the hope that it will be useful,
--   but WITHOUT ANY WARRANTY; without even the implied warranty of
--   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
--   GNU General Public License for more details.

-- This file is for lua-functionality that is specific to a given
-- ruleset. When freeciv loads a ruleset, it also loads script
-- file called 'default.lua'. The one loaded if your ruleset
-- does not provide an override is default/default.lua.


-- Place Ruins at the location of the destroyed city.
function city_destroyed_callback(city, loser, destroyer)
  city.tile:create_extra("Ruins", NIL)
  -- continue processing
  return false
end

signal.connect("city_destroyed", "city_destroyed_callback")

-- Add random labels to the map.
function place_map_labels()
  local mountains = 0
  local deep_oceans = 0
  local deserts = 0
  local glaciers = 0
  local selected_mountain = 0
  local selected_ocean = 0
  local selected_desert = 0
  local selected_glacier = 0

  -- Count the tiles that has a terrain type that may get a label.
  for place in whole_map_iterate() do
    local terr = place.terrain
    local tname = terr:rule_name()
    if tname == "Mountains" then
      mountains = mountains + 1
    elseif tname == "Deep Ocean" then
      deep_oceans = deep_oceans + 1
    elseif tname == "Desert" then
      deserts = deserts + 1
    elseif tname == "Glacier" then
      glaciers = glaciers + 1
    end
  end

  -- Decide if a label should be included and, in case it should, where.
  if random(1, 100) <= 75 then
    selected_mountain = random(1, mountains)
  end
  if random(1, 100) <= 75 then
    selected_ocean = random(1, deep_oceans)
  end
  if random(1, 100) <= 75 then
    selected_desert = random(1, deserts)
  end
  if random(1, 100) <= 75 then
    selected_glacier = random(1, glaciers)
  end

  -- Place the included labels at the location determined above.
  for place in whole_map_iterate() do
    local terr = place.terrain
    local tname = terr:rule_name()

    if tname == "Mountains" then
      selected_mountain = selected_mountain - 1
      if selected_mountain == 0 then
        place:set_label(_("Highest Peak"))
      end
    elseif tname == "Deep Ocean" then
      selected_ocean = selected_ocean - 1
      if selected_ocean == 0 then
        place:set_label(_("Deep Trench"))
      end
    elseif tname == "Desert" then
      selected_desert = selected_desert - 1
      if selected_desert == 0 then
        place:set_label(_("Scorched Spot"))
      end
    elseif tname == "Glacier" then
      selected_glacier = selected_glacier - 1
      if selected_glacier == 0 then
        place:set_label(_("Frozen Lake"))
      end
    end
  end

  return false
end

signal.connect("map_generated", "place_map_labels")

local classic_resource_extras = {
  "Gold", "Iron", "Game", "Furs", "Coal", "Fish", "Fruit", "Gems",
  "Buffalo", "Wheat", "Oasis", "Peat", "Pheasant", "Resources",
  "Ivory", "Silk", "Spice", "Whales", "Wine", "Oil", "Pearls",
  "Salt", "Tea", "Uranium"
}

local hidden_resource_by_terrain = {
  ["Desert"] = { "Salt", "Oil" },
  ["Glacier"] = { "Oil", "Ivory" },
  ["Hills"] = { "Coal", "Tea" },
  ["Jungle"] = { "Gems", "Tea" },
  ["Mountains"] = { "Gold", "Iron", "Uranium" },
  ["Plains"] = { "Salt" },
  ["Swamp"] = { "Peat" },
  ["Tundra"] = { "Furs" }
}

local depletable_resources = {
  ["Coal"] = true,
  ["Gold"] = true,
  ["Iron"] = true,
  ["Oil"] = true,
  ["Peat"] = true,
  ["Salt"] = true,
  ["Uranium"] = true
}

local function tile_has_resource(tile)
  for _, extra in ipairs(classic_resource_extras) do
    if tile:has_extra(extra) then
      return true
    end
  end

  return false
end

local function is_prospector(unit)
  local utype = unit.utype

  return utype:has_role("Explorer") or utype:has_flag("Workers")
end

local function discover_hidden_resource(unit, tile)
  if tile == nil or tile.terrain == nil or tile_has_resource(tile) then
    return
  end

  local choices = hidden_resource_by_terrain[tile.terrain:rule_name()]
  if choices == nil then
    return
  end

  local chance = 5
  if unit.utype:has_role("Explorer") then
    chance = 12
  end

  if random(1, 100) <= chance then
    tile:create_extra(choices[random(1, #choices)])
  end
end

function unit_moved_resource_discovery_callback(unit, src_tile, dst_tile)
  if unit ~= nil and is_prospector(unit) then
    discover_hidden_resource(unit, dst_tile)
  end

  return false
end

signal.connect("unit_moved", "unit_moved_resource_discovery_callback")

function resource_depletion_callback(turn, year)
  for place in whole_map_iterate() do
    if place:has_extra("Mine") or place:has_extra("Oil Well") then
      for resource, _ in pairs(depletable_resources) do
        if place:has_extra(resource) and random(1, 1000) <= 2 then
          place:remove_extra(resource)
          break
        end
      end
    end
  end

  return false
end

signal.connect("turn_begin", "resource_depletion_callback")
