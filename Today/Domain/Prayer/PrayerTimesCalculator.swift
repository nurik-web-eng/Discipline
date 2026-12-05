import Foundation

struct PrayerDay: Sendable {
    let startOfDay: Date
    let times: [Prayer: Date]
    let appliedRule: HighLatitudeRule?

    func time(for prayer: Prayer) -> Date? {
        times[prayer]
    }

    /// Намазы в порядке совершения, без восхода.
    func prayerTimes() -> [(prayer: Prayer, date: Date)] {
        Prayer.obligatory
            .compactMap { prayer -> (prayer: Prayer, date: Date)? in
                guard let date = times[prayer] else { return nil }
                return (prayer, date)
            }
            .sorted { $0.date < $1.date }
    }
}

/// Расчёт времён намаза по солнечной позиции. Без сети и сторонних API.
/// Математика перенесена из проверенной версии, которая совпала с эталоном до минуты.
struct PrayerTimesCalculator: Sendable {
    let settings: PrayerSettings

    func day(containing date: Date, calendar baseCalendar: Calendar = .current) -> PrayerDay {
        var calendar = baseCalendar
        if let zone = TimeZone(identifier: settings.timeZoneIdentifier) {
            calendar.timeZone = zone
        }

        let startOfDay = calendar.startOfDay(for: date)
        let components = calendar.dateComponents([.year, .month, .day], from: startOfDay)
        let year = components.year ?? 2000
        let month = components.month ?? 1
        let dayNumber = components.day ?? 1

        let julian = Self.julianDay(year: year, month: month, day: dayNumber)
        let position = Self.sunPosition(julian)
        let noonUTC = Self.fixHour(12.0 - position.equation) - settings.longitude / 15.0

        func time(atAltitude altitude: Double, counterClockwise: Bool) -> Double? {
            Self.angleTime(altitude: altitude,
                           declination: position.declination,
                           latitude: settings.latitude,
                           noon: noonUTC,
                           counterClockwise: counterClockwise)
        }

        let sunriseUTC = time(atAltitude: 0.833, counterClockwise: true)
        let sunsetUTC = time(atAltitude: 0.833, counterClockwise: false)
        var fajrUTC = time(atAltitude: settings.method.fajrAngle, counterClockwise: true)
        let asrUTC = Self.asrTime(shadowFactor: settings.madhab.shadowFactor,
                                  declination: position.declination,
                                  latitude: settings.latitude,
                                  noon: noonUTC)

        var ishaUTC: Double?
        if let extraMinutes = settings.method.ishaMinutesAfterMaghrib, let sunset = sunsetUTC {
            ishaUTC = sunset + Double(extraMinutes) / 60.0
        } else {
            ishaUTC = time(atAltitude: settings.method.ishaAngle, counterClockwise: false)
        }

        var appliedRule: HighLatitudeRule?
        if (fajrUTC == nil || ishaUTC == nil), let sunrise = sunriseUTC, let sunset = sunsetUTC {
            appliedRule = settings.highLatitudeRule
            var night = 24.0 - (sunset - sunrise)
            if night < 0 { night += 24.0 }

            switch settings.highLatitudeRule {
            case .angleBased:
                if fajrUTC == nil {
                    fajrUTC = sunrise - night * settings.method.fajrAngle / 60.0
                }
                if ishaUTC == nil {
                    let angle = settings.method.ishaAngle > 0 ? settings.method.ishaAngle : 17.0
                    ishaUTC = sunset + night * angle / 60.0
                }
            case .middleOfNight:
                if fajrUTC == nil { fajrUTC = sunrise - night / 2.0 }
                if ishaUTC == nil { ishaUTC = sunset + night / 2.0 }
            }
        }

        let offsetHours = Double(calendar.timeZone.secondsFromGMT(for: startOfDay)) / 3600.0

        func localDate(fromUTCHours hours: Double, prayer: Prayer) -> Date {
            let adjustment = Double(settings.offset(for: prayer)) / 60.0
            let localMinutes = ((hours + offsetHours + adjustment) * 60.0).rounded()
            return startOfDay.addingTimeInterval(localMinutes * 60.0)
        }

        var times: [Prayer: Date] = [:]
        if let value = fajrUTC { times[.fajr] = localDate(fromUTCHours: value, prayer: .fajr) }
        if let value = sunriseUTC { times[.sunrise] = localDate(fromUTCHours: value, prayer: .sunrise) }
        times[.dhuhr] = localDate(fromUTCHours: noonUTC, prayer: .dhuhr)
        if let value = asrUTC { times[.asr] = localDate(fromUTCHours: value, prayer: .asr) }
        if let value = sunsetUTC { times[.maghrib] = localDate(fromUTCHours: value, prayer: .maghrib) }
        if let value = ishaUTC { times[.isha] = localDate(fromUTCHours: value, prayer: .isha) }

        return PrayerDay(startOfDay: startOfDay, times: times, appliedRule: appliedRule)
    }

    func days(from date: Date, count: Int, calendar: Calendar = .current) -> [PrayerDay] {
        guard count > 0 else { return [] }
        return (0..<count).map { offset in
            let day = calendar.date(byAdding: .day, value: offset, to: date) ?? date
            return self.day(containing: day, calendar: calendar)
        }
    }
}

// MARK: - Астрономия

extension PrayerTimesCalculator {

    private static let degreesPerRadian = 180.0 / Double.pi

    private static func sinDeg(_ value: Double) -> Double { sin(value / degreesPerRadian) }
    private static func cosDeg(_ value: Double) -> Double { cos(value / degreesPerRadian) }
    private static func tanDeg(_ value: Double) -> Double { tan(value / degreesPerRadian) }
    private static func asinDeg(_ value: Double) -> Double { asin(value) * degreesPerRadian }
    private static func acosDeg(_ value: Double) -> Double { acos(value) * degreesPerRadian }
    private static func atan2Deg(y: Double, x: Double) -> Double { atan2(y, x) * degreesPerRadian }

    private static func arccotDeg(_ value: Double) -> Double {
        atan(1.0 / value) * degreesPerRadian
    }

    private static func fixAngle(_ angle: Double) -> Double {
        angle - 360.0 * (angle / 360.0).rounded(.down)
    }

    private static func fixHour(_ hour: Double) -> Double {
        hour - 24.0 * (hour / 24.0).rounded(.down)
    }

    private static func julianDay(year: Int, month: Int, day: Int) -> Double {
        var y = Double(year)
        var m = Double(month)
        if m <= 2 {
            y -= 1
            m += 12
        }
        let a = (y / 100.0).rounded(.down)
        let b = 2.0 - a + (a / 4.0).rounded(.down)
        let first = (365.25 * (y + 4716.0)).rounded(.down)
        let second = (30.6001 * (m + 1.0)).rounded(.down)
        return first + second + Double(day) + b - 1524.5
    }

    private static func sunPosition(_ julian: Double) -> (declination: Double, equation: Double) {
        let d = julian - 2451545.0
        let g = fixAngle(357.529 + 0.98560028 * d)
        let q = fixAngle(280.459 + 0.98564736 * d)
        let l = fixAngle(q + 1.915 * sinDeg(g) + 0.020 * sinDeg(2.0 * g))
        let e = 23.439 - 0.00000036 * d

        let rightAscension = atan2Deg(y: cosDeg(e) * sinDeg(l), x: cosDeg(l)) / 15.0
        let equation = q / 15.0 - fixHour(rightAscension)
        let declination = asinDeg(sinDeg(e) * sinDeg(l))
        return (declination, equation)
    }

    private static func angleTime(altitude: Double,
                                  declination: Double,
                                  latitude: Double,
                                  noon: Double,
                                  counterClockwise: Bool) -> Double? {
        let denominator = cosDeg(declination) * cosDeg(latitude)
        guard abs(denominator) > 0.0000001 else { return nil }

        let numerator = -sinDeg(altitude) - sinDeg(declination) * sinDeg(latitude)
        let cosine = numerator / denominator
        guard cosine >= -1.0, cosine <= 1.0 else { return nil }

        let hours = acosDeg(cosine) / 15.0
        return counterClockwise ? noon - hours : noon + hours
    }

    private static func asrTime(shadowFactor: Double,
                                declination: Double,
                                latitude: Double,
                                noon: Double) -> Double? {
        let altitude = -arccotDeg(shadowFactor + tanDeg(abs(latitude - declination)))
        return angleTime(altitude: altitude,
                         declination: declination,
                         latitude: latitude,
                         noon: noon,
                         counterClockwise: false)
    }
}
