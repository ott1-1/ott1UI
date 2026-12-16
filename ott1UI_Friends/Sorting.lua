-- ott1UI Friends: Sorting module.
function SortFriendNames(a, b)
    local aCategory, bCategory = a.sortCategory, b.sortCategory
    if not aCategory then aCategory = a.inGame and 1 or a.online and 2 or 3 end
    if not bCategory then bCategory = b.inGame and 1 or b.online and 2 or 3 end
    if aCategory ~= bCategory then return aCategory < bCategory end
    local aName, bName = a.sortKey, b.sortKey
    if not aName then aName = string.lower(tostring(a.battleTag or a.bnetAccountName or a.accountName or a.name or "")) end
    if not bName then bName = string.lower(tostring(b.battleTag or b.bnetAccountName or b.accountName or b.name or "")) end
    if aName ~= bName then return aName < bName end
    local aKey, bKey = a.key or "", b.key or ""
    return aKey < bKey
end

function AppendSortedFriendBuckets(groupFriends, ordered)
    local scratch = friendSortScratch
    local count = #groupFriends
    for i = 1, count do scratch[i] = groupFriends[i] end
    for i = count + 1, #scratch do scratch[i] = nil end
    table.sort(scratch, SortFriendNames)
    for i = 1, count do ordered[#ordered + 1] = scratch[i] end
end

function SortGroupNames(a, b)
    return string.lower(a) < string.lower(b)
end
