.pragma library
// Matching for the extras above the search results: actions, toggles, games, misspelt apps.

// "turn on wifi", "settings bluetooth" → "wifi", "bluetooth"
function clean(query) {
    return String(query).toLowerCase().trim()
        .replace(/^(turn on|turn off|switch on|switch off|toggle|enable|disable|settings?|open)\s+/, "")
        .replace(/\s+(on|off)$/, "")
}

// does the query name one of `words`? Typing the start of a word is enough ("blu" → bluetooth).
function names(query, words) {
    const q = clean(query)
    if (q.length < 2) return false
    for (const w of words) {
        const word = String(w).toLowerCase()
        if (word.indexOf(q) === 0 || (q.indexOf(word) === 0 && word.length >= 3)) return true
    }
    return false
}

// power and session actions by their Kicker id, with the other words people use for them
const powerWords = {
    "lock-screen": ["lock", "lock screen"],
    "logout": ["log out", "logout", "sign out", "log off"],
    "save-session": ["save session"],
    "switch-user": ["switch user", "change user", "other user"],
    "suspend": ["sleep", "suspend"],
    "hibernate": ["hibernate"],
    "reboot": ["restart", "reboot"],
    "shutdown": ["shut down", "shutdown", "power off", "turn off"]
}
function powerMatches(query, list) {
    return list.filter(p => names(query, (powerWords[p.id] || []).concat([p.name])))
}

// games whose name holds the query, or whose initials are it ("rdr" → Red Dead Redemption)
function gameMatches(query, games, max) {
    const q = String(query).toLowerCase().trim()
    if (q.length < 2) return []
    const out = []
    for (const g of games) {
        const n = g.name.toLowerCase()
        const initials = n.split(/[\s:\-–]+/).filter(w => w).map(w => w[0]).join("")
        const at = n.indexOf(q)
        if (at === 0 || n.indexOf(" " + q) >= 0) out.push({ g: g, score: 0 })
        else if (at > 0) out.push({ g: g, score: 1 })
        else if (q.length >= 2 && initials.indexOf(q) === 0) out.push({ g: g, score: 1 })
    }
    out.sort((a, b) => a.score - b.score)
    return out.slice(0, max).map(x => x.g)
}

// edit distance with swaps (optimal string alignment)
function distance(a, b) {
    const m = a.length, n = b.length
    const d = []
    for (let i = 0; i <= m; i++) { d.push([i]); }
    for (let j = 1; j <= n; j++) d[0][j] = j
    for (let i = 1; i <= m; i++) {
        for (let j = 1; j <= n; j++) {
            const cost = a[i - 1] === b[j - 1] ? 0 : 1
            let v = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost)
            if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) v = Math.min(v, d[i - 2][j - 2] + 1)
            d[i][j] = v
        }
    }
    return d[m][n]
}

// apps whose name, or a word in it, is a typo away from the query ("dolpin" → Dolphin).
// Only when no app name holds the query as it was typed: then it isn't a typo.
function closeApps(query, apps, max) {
    const q = String(query).toLowerCase().trim()
    if (q.length < 4 || q.indexOf(" ") >= 0) return []
    for (const a of apps) if (a.name.toLowerCase().indexOf(q) >= 0) return []
    const allowed = q.length >= 7 ? 2 : 1
    const out = []
    for (const a of apps) {
        let best = 99
        for (const w of a.name.toLowerCase().split(/[\s\-_.]+/)) {
            if (!w) continue
            // typos rarely hit the first letter; skipping those keeps "blue" from finding Blender
            if (w[0] !== q[0] || w.length < 3) continue
            // compare with the start of the word: same length, or one letter more or less for longer words
            const spread = q.length >= 6 ? 1 : 0
            for (let len = q.length - spread; len <= q.length + spread; len++) {
                if (len > w.length) continue
                best = Math.min(best, distance(q, w.slice(0, len)))
            }
        }
        if (best <= allowed) out.push({ a: a, d: best })
    }
    out.sort((x, y) => x.d - y.d || x.a.name.localeCompare(y.a.name))
    return out.slice(0, max).map(x => x.a)
}
