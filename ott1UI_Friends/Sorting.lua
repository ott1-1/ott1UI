-- ott1UI Friends: Sorting module.
function SortFriendNames(a, b)
    local aName = string.lower(tostring(a.battleTag or a.bnetAccountName or a.accountName or a.name or ""))
    local bName = string.lower(tostring(b.battleTag or b.bnetAccountName or b.accountName or b.name or ""))
    if aName ~= bName then return aName < bName end
    return tostring(a.key or "") < tostring(b.key or "")
end

function AppendSortedFriendBuckets(groupFriends, ordered)
    for category = 1, 3 do
        for i = #friendSortScratch, 1, -1 do friendSortScratch[i] = nil end
        for _, friend in ipairs(groupFriends) do
            local friendCategory = friend.inGame and 1 or friend.online and 2 or 3
            if friendCategory == category then
                friendSortScratch[#friendSortScratch + 1] = friend
            end
        end
        table.sort(friendSortScratch, SortFriendNames)
        for _, friend in ipairs(friendSortScratch) do ordered[#ordered + 1] = friend end
    end
end

function SortGroupNames(a, b)
    return string.lower(a) < string.lower(b)
end

