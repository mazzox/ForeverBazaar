local _, ns = ...

local StoreManager = {}
ns.StoreManager = StoreManager

-- In-memory directory of discovered storefronts keyed by full player name
StoreManager.stores = {}
StoreManager.TTL_SECONDS = 20 * 60 -- 20 minutes

local function IsPlayerIgnored(playerName)
    if not playerName then return false end
    if C_FriendList and C_FriendList.IsIgnored then
        return C_FriendList.IsIgnored(playerName)
    elseif IsIgnored then
        return IsIgnored(playerName)
    end
    return false
end

function StoreManager:UpsertSummary(summary)
    if not summary or not summary.owner then return end
    if IsPlayerIgnored(summary.owner) then return end

    local existing = self.stores[summary.owner]
    if existing then
        existing.shopName = summary.shopName
        existing.zone = summary.zone
        existing.status = summary.status
        existing.presetId = summary.presetId
        existing.pattern = summary.pattern
        existing.emblem = summary.emblem or existing.emblem
        existing.categories = summary.categories
        existing.tagline = summary.tagline
        existing.lastSeen = time()
    else
        summary.services = summary.services or {}
        summary.hasFullDetails = false
        summary.lastSeen = time()
        self.stores[summary.owner] = summary
    end
end

function StoreManager:UpsertFullStore(fullStore)
    if not fullStore or not fullStore.owner then return end
    if IsPlayerIgnored(fullStore.owner) then return end

    local existing = self.stores[fullStore.owner]
    if existing and existing.categories then
        fullStore.categories = existing.categories
    end
    fullStore.hasFullDetails = true
    fullStore.lastSeen = time()
    self.stores[fullStore.owner] = fullStore
end

function StoreManager:PruneExpired()
    local now = time()
    for owner, store in pairs(self.stores) do
        if IsPlayerIgnored(owner) or (now - (store.lastSeen or 0)) > self.TTL_SECONDS then
            self.stores[owner] = nil
        end
    end
end

function StoreManager:IsFavorite(owner)
    return ns.db and ns.db.favorites and ns.db.favorites[owner] == true
end

function StoreManager:ToggleFavorite(owner)
    if not ns.db or not ns.db.favorites or not owner then return false end
    if ns.db.favorites[owner] then
        ns.db.favorites[owner] = nil
        return false
    else
        ns.db.favorites[owner] = true
        return true
    end
end

function StoreManager:GetAllStores()
    self:PruneExpired()
    local list = {}
    for _, store in pairs(self.stores) do
        table.insert(list, store)
    end
    return list
end
