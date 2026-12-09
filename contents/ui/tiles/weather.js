.pragma library
// Weather helpers that need no network: sun times, feels-like temperature, kinds of weather.

// Sunrise and sunset (local Date objects) for `date` at lat/lon, using the NOAA
// approximation (accurate to a minute or two). null where the sun doesn't rise or set.
function sunTimes(date, lat, lon) {
    if (isNaN(lat) || isNaN(lon)) return null
    const rad = Math.PI / 180
    const y = date.getFullYear(), m = date.getMonth(), d = date.getDate()
    const dayOfYear = Math.round((Date.UTC(y, m, d) - Date.UTC(y, 0, 0)) / 86400000)
    const lngHour = lon / 15
    function at(rising) {
        const t = dayOfYear + ((rising ? 6 : 18) - lngHour) / 24
        const M = 0.9856 * t - 3.289
        let L = M + 1.916 * Math.sin(M * rad) + 0.020 * Math.sin(2 * M * rad) + 282.634
        L = ((L % 360) + 360) % 360
        let RA = Math.atan(0.91764 * Math.tan(L * rad)) / rad
        RA = ((RA % 360) + 360) % 360
        RA = (RA + Math.floor(L / 90) * 90 - Math.floor(RA / 90) * 90) / 15
        const sinDec = 0.39782 * Math.sin(L * rad)
        const cosDec = Math.cos(Math.asin(sinDec))
        const cosH = (Math.cos(90.833 * rad) - sinDec * Math.sin(lat * rad)) / (cosDec * Math.cos(lat * rad))
        if (cosH > 1 || cosH < -1) return null
        const H = (rising ? 360 - Math.acos(cosH) / rad : Math.acos(cosH) / rad) / 15
        const T = H + RA - 0.06571 * t - 6.622
        const UT = (((T - lngHour) % 24) + 24) % 24
        return new Date(Date.UTC(y, m, d) + UT * 3600000)
    }
    const rise = at(true), set = at(false)
    return rise && set ? { sunrise: rise, sunset: set } : null
}

// "night", "dawn", "day" or "dusk" at `now`; dawn and dusk are the 45 minutes around
// sunrise and sunset. Falls back to the icon name when the sun times are unknown.
function phase(now, lat, lon, iconName) {
    const s = sunTimes(now, lat, lon)
    if (!s) return String(iconName).indexOf("night") >= 0 ? "night" : "day"
    const t = now.getTime(), w = 45 * 60000
    if (Math.abs(t - s.sunrise.getTime()) < w) return "dawn"
    if (Math.abs(t - s.sunset.getTime()) < w) return "dusk"
    return t > s.sunrise.getTime() && t < s.sunset.getTime() ? "day" : "night"
}

// Apparent temperature (Steadman, as used by the Australian Bureau of Meteorology):
// °C from air temperature °C, relative humidity % and wind m/s.
function feelsLike(tempC, humidity, windMs) {
    if (isNaN(tempC)) return NaN
    const rh = isNaN(humidity) ? 50 : humidity
    const ws = isNaN(windMs) ? 0 : windMs
    const e = rh / 100 * 6.105 * Math.exp(17.27 * tempC / (237.7 + tempC))
    return tempC + 0.33 * e - 0.70 * ws - 4.00
}

// KUnitConversion speed ids → m/s
function toMs(v, unit) {
    v = Number(v)
    switch (Number(unit)) {
    case 9000: return v
    case 9001: return v / 3.6
    case 9002: return v * 0.44704
    case 9003: return v * 0.3048
    case 9005: return v * 0.514444
    case 9008: return 0.836 * Math.pow(v, 1.5)          // Beaufort
    }
    return v / 3.6                                       // assume km/h
}

// the kind of sky an icon name shows: clear, partly, cloudy, rain, storm, snow, sleet or fog
function kind(iconName) {
    const i = String(iconName)
    if (i.indexOf("storm") >= 0) return "storm"
    if (i.indexOf("freezing") >= 0 || i.indexOf("hail") >= 0 || i.indexOf("snow-rain") >= 0 || i.indexOf("rain-snow") >= 0) return "sleet"
    if (i.indexOf("snow") >= 0) return "snow"
    if (i.indexOf("shower") >= 0 || i.indexOf("rain") >= 0 || i.indexOf("drizzle") >= 0) return "rain"
    if (i.indexOf("fog") >= 0 || i.indexOf("mist") >= 0 || i.indexOf("haze") >= 0) return "fog"
    // Plasma's names: few-clouds and clouds are partly cloudy, many-clouds and overcast are not
    if (i.indexOf("overcast") >= 0 || i.indexOf("many-clouds") >= 0) return "cloudy"
    if (i.indexOf("clouds") >= 0) return "partly"
    if (i.indexOf("clear") >= 0) return "clear"
    return "partly"
}
// light rain or snow ("scattered" showers) gets fewer drops
function light(iconName) { return String(iconName).indexOf("scattered") >= 0 }

// Open-Meteo / WMO weather code → Plasma weather icon
function iconForCode(code, isDay) {
    const n = isDay ? "" : "-night"
    if (code === 0) return "weather-clear" + n
    if (code === 1 || code === 2) return "weather-few-clouds" + n
    if (code === 3) return "weather-overcast"
    if (code === 45 || code === 48) return "weather-fog"
    if (code >= 51 && code <= 55) return "weather-showers-scattered"
    if (code === 56 || code === 57 || code === 66 || code === 67) return "weather-freezing-rain"
    if (code >= 61 && code <= 65) return "weather-showers"
    if (code >= 71 && code <= 77) return "weather-snow"
    if (code >= 80 && code <= 82) return "weather-showers"
    if (code === 85 || code === 86) return "weather-snow-scattered"
    if (code >= 95) return "weather-storm"
    return "weather-clouds" + n
}

// compass point for a direction in degrees
function compass(deg) {
    const p = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    return p[Math.round(((deg % 360) + 360) % 360 / 45) % 8]
}
