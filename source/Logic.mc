import Toybox.Activity;
import Toybox.Lang;
import Toybox.Math;

// Zielart des aktuellen Schritts
enum {
    KIND_NONE,
    KIND_PACE,
    KIND_HR
}

// Rechnen und Formatieren ohne Zugriff auf Uhr oder Display, damit es testbar bleibt.
// Pace wird ueberall in ganzen Sekunden pro km gerechnet, Puls in bpm.
module Logic {

    // Anteil des gruenen Zielbereichs am Tacho: von 30 % bis 70 %
    const G_LO = 0.3;
    const G_HI = 0.7;
    // So weit reicht der Tacho links und rechts ueber das Ziel hinaus
    const SPAN_PACE = 20.0;
    const SPAN_HR = 12.0;

    // m/s -> s/km, null bei Stillstand oder langsamer als 20:00/km
    function paceSec(speed as Numeric?) as Number? {
        if (speed == null || speed < 0.84) {
            return null;
        }
        return Math.round(1000.0 / speed).toNumber();
    }

    // Liefert [Art, links, rechts]: links = langsame Pace bzw. niedriger Puls.
    function decodeTarget(type as Number?, lo as Numeric?, hi as Numeric?, zones as Array<Number>?) as Array<Number> {
        var none = [KIND_NONE, 0, 0] as Array<Number>;
        if (type == null || lo == null || hi == null) {
            return none;
        }
        if (type == Activity.WORKOUT_STEP_TARGET_SPEED || type == Activity.WORKOUT_STEP_TARGET_SPEED_LAP) {
            return decodeSpeed(lo.toFloat(), hi.toFloat());
        }
        if (type == Activity.WORKOUT_STEP_TARGET_HEART_RATE || type == Activity.WORKOUT_STEP_TARGET_HEART_RATE_LAP) {
            return decodeHr(lo.toNumber(), hi.toNumber(), zones);
        }
        return none;
    }

    function decodeSpeed(a as Float, b as Float) as Array<Number> {
        // Je nach Quelle m/s oder mm/s
        if (a > 100.0 || b > 100.0) {
            a = a / 1000.0;
            b = b / 1000.0;
        }
        if (a <= 0.0) { a = b; }
        if (b <= 0.0) { b = a; }
        var pa = paceSec(a);
        var pb = paceSec(b);
        if (pa == null || pb == null) {
            return [KIND_NONE, 0, 0] as Array<Number>;
        }
        return (pa > pb ? [KIND_PACE, pa, pb] : [KIND_PACE, pb, pa]) as Array<Number>;
    }

    // FIT: Werte ueber 100 sind bpm + 100, 1-5 ohne zweiten Wert eine Zonennummer,
    // sonst Prozent der maximalen Herzfrequenz.
    // zones = [Min Z1, Max Z1, Max Z2, Max Z3, Max Z4, Max Z5]
    function decodeHr(lo as Number, hi as Number, zones as Array<Number>?) as Array<Number> {
        var a = 0;
        var b = 0;
        var haveZones = zones != null && zones.size() >= 6;
        if (lo >= 1 && lo <= 5 && (hi == 0 || (hi >= lo && hi <= 5))) {
            if (haveZones) {
                a = zones[lo - 1] + (lo > 1 ? 1 : 0);
                b = zones[hi == 0 ? lo : hi];
            }
        } else {
            var maxHr = haveZones ? zones[5] : 0;
            a = hrValue(lo, maxHr);
            b = hrValue(hi, maxHr);
        }
        if (a <= 0 || b <= 0) {
            return [KIND_NONE, 0, 0] as Array<Number>;
        }
        return (a <= b ? [KIND_HR, a, b] : [KIND_HR, b, a]) as Array<Number>;
    }

    function hrValue(v as Number, maxHr as Number) as Number {
        if (v > 100) {
            return v - 100;
        }
        return Math.round(v * maxHr / 100.0).toNumber();
    }

    // -1 = unter dem Ziel (zu langsam / Puls zu niedrig), 0 = im Ziel, 1 = darueber
    function judge(kind as Number, left as Number, right as Number, v as Number) as Number {
        var tol = left == right ? (kind == KIND_PACE ? 3 : 2) : 0;
        if (kind == KIND_PACE) {
            if (v > left + tol) { return -1; }
            if (v < right - tol) { return 1; }
            return 0;
        }
        if (v < left - tol) { return -1; }
        if (v > right + tol) { return 1; }
        return 0;
    }

    // Zeigerstellung 0.0 (links) bis 1.0 (rechts); rechts ist immer schneller bzw. hoeher
    function needle(kind as Number, left as Number, right as Number, v as Number) as Float {
        var l = left.toFloat();
        var r = right.toFloat();
        var x = v.toFloat();
        var span = SPAN_HR;
        if (kind == KIND_PACE) {
            l = -l;
            r = -r;
            x = -x;
            span = SPAN_PACE;
        }
        if (left == right) {
            var tol = kind == KIND_PACE ? 3.0 : 2.0;
            l -= tol;
            r += tol;
        }
        var f;
        if (x < l) {
            f = G_LO - (l - x) / span * G_LO;
        } else if (x > r) {
            f = G_HI + (x - r) / span * (1.0 - G_HI);
        } else {
            f = G_LO + (x - l) / (r - l) * (G_HI - G_LO);
        }
        return clamp(f);
    }

    // Zeigerstellung auf fuenf gleich breiten Pulszonen
    function zoneNeedle(zones as Array<Number>, hr as Number) as Float {
        for (var i = 1; i <= 5; i++) {
            if (hr <= zones[i]) {
                var from = zones[i - 1];
                var width = zones[i] - from;
                var part = width > 0 ? (hr - from).toFloat() / width : 0.0;
                return clamp((i - 1 + (part < 0 ? 0.0 : part)) / 5.0);
            }
        }
        return 1.0;
    }

    function zoneOf(zones as Array<Number>, hr as Number) as Number {
        for (var i = 1; i < 5; i++) {
            if (hr <= zones[i]) {
                return i;
            }
        }
        return 5;
    }

    // Garmins Farbbereiche der Schrittfrequenz: 1 = rot (unter 153) bis 5 = lila (ueber 183).
    // 0 = ohne Farbe: kein Wert oder Gehen (unter 130)
    function cadenceZone(spm as Number?) as Number {
        if (spm == null || spm < 130) { return 0; }
        if (spm < 153) { return 1; }
        if (spm < 164) { return 2; }
        if (spm < 174) { return 3; }
        if (spm <= 183) { return 4; }
        return 5;
    }

    function clamp(f as Numeric) as Float {
        if (f < 0.0) { return 0.0; }
        if (f > 1.0) { return 1.0; }
        return f.toFloat();
    }

    // Sekunden als m:ss oder h:mm:ss
    function clock(sec as Number) as String {
        if (sec < 0) { sec = 0; }
        if (sec >= 3600) {
            return (sec / 3600) + ":" + ((sec % 3600) / 60).format("%02d") + ":" + (sec % 60).format("%02d");
        }
        return (sec / 60) + ":" + (sec % 60).format("%02d");
    }

    // Reststrecke, auf 10 m aufgerundet: "640 m", "1,20 km"
    function distance(m as Numeric) as String {
        if (m < 0) { m = 0; }
        var tens = Math.ceil(m / 10.0).toNumber() * 10;
        if (tens < 1000) {
            return tens + " m";
        }
        return (tens / 1000) + "," + ((tens % 1000) / 10).format("%02d") + " km";
    }

    function rangeText(kind as Number, left as Number, right as Number) as String {
        if (kind == KIND_PACE) {
            return left == right ? clock(left) + " /km" : clock(right) + "–" + clock(left) + " /km";
        }
        return left == right ? left + " bpm" : left + "–" + right + " bpm";
    }
}
