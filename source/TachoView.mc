import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.UserProfile;
import Toybox.WatchUi;

// Koordinaten gelten fuer 454 px (Forerunner 965) und werden mit mS skaliert.
class TachoView extends WatchUi.DataField {
    const ARC_START = 200;
    const ARC_SPAN = 220;
    const C_BELOW = 0x2E8BFF;
    const C_IN = 0x22C55E;
    const C_ABOVE = 0xFF4D3D;
    const C_DIM = 0xA8A8A8;
    const C_LINE = 0x404040;
    const ZONE_COLORS = [0x8A8A8A, 0x2E8BFF, 0x22C55E, 0xFF9F1C, 0xFF4D3D] as Array<Number>;
    // Schrittfrequenz, Index aus Logic.cadenceZone
    const CADENCE_COLORS = [0xFFFFFF, 0xFF4D3D, 0xFF9F1C, 0x22C55E, 0x2E8BFF, 0xB266FF] as Array<Number>;

    // Aktueller Schritt
    var mInWorkout as Boolean = false;
    var mLabel as String = "";
    var mKind as Number = KIND_NONE;
    var mLeft as Number = 0;
    var mRight as Number = 0;
    var mDurType as Number = -1;
    var mDurValue as Numeric = 0;
    var mSignature as String = "";

    // Messwerte
    var mTimer as Number = 0;
    var mDist as Float = 0.0;
    var mHr as Number? = null;
    var mCadence as Number? = null;
    var mPace as Number? = null;
    var mSpeeds as Array<Float> = [] as Array<Float>;
    var mZones as Array<Number>? = null;

    // Beginn des Schritts
    var mStepTimer as Number = 0;
    var mStepDist as Float = 0.0;

    hidden var mS as Float = 1.0;
    hidden var mFBig as FontType = Graphics.FONT_NUMBER_HOT;
    hidden var mFRest as FontType = Graphics.FONT_NUMBER_MEDIUM;
    hidden var mFSide as FontType = Graphics.FONT_NUMBER_MILD;
    hidden var mFText as FontType = Graphics.FONT_TINY;
    hidden var mFSmall as FontType = Graphics.FONT_XTINY;

    function initialize() {
        DataField.initialize();
        var z = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_RUNNING);
        if (z != null && z.size() >= 6) {
            mZones = z;
        }
    }

    function onLayout(dc as Dc) as Void {
        mS = dc.getWidth() / 454.0;
        mFBig = font(152, Graphics.FONT_NUMBER_HOT);
        mFRest = font(100, Graphics.FONT_NUMBER_MEDIUM);
        mFSide = font(84, Graphics.FONT_NUMBER_MILD);
        mFText = font(36, Graphics.FONT_TINY);
        mFSmall = font(27, Graphics.FONT_XTINY);
    }

    hidden function font(size as Number, fallback as FontType) as FontType {
        var f = Graphics.getVectorFont({:face => "RobotoCondensedBold", :size => Math.round(size * mS).toNumber()});
        return f != null ? f : fallback;
    }

    // ---------- Schrittwechsel ----------

    function onWorkoutStarted() as Void {
        startStep();
    }

    function onWorkoutStepComplete() as Void {
        startStep();
    }

    function onTimerReset() as Void {
        mTimer = 0;
        mDist = 0.0;
        startStep();
    }

    hidden function startStep() as Void {
        var info = Activity.getActivityInfo();
        if (info != null) {
            readProgress(info);
        }
        mStepTimer = mTimer;
        mStepDist = mDist;
    }

    hidden function readProgress(info as Activity.Info) as Void {
        var t = info.timerTime;
        var d = info.elapsedDistance;
        mTimer = t != null ? t : 0;
        mDist = d != null ? d : 0.0;
    }

    // ---------- Einmal pro Sekunde ----------

    function compute(info as Activity.Info) as Void {
        if (Demo.fill(self)) {
            return;
        }
        readProgress(info);
        mHr = info.currentHeartRate;
        mCadence = info.currentCadence;
        addSpeed(info.currentSpeed);
        readStep();
        StepLog.values(self);
    }

    // Pace als Mittel der letzten 3 Sekunden, damit Zahl und Zeiger ruhiger laufen
    hidden function addSpeed(speed as Float?) as Void {
        if (speed == null) {
            mSpeeds = [] as Array<Float>;
            mPace = null;
            return;
        }
        mSpeeds.add(speed);
        if (mSpeeds.size() > 3) {
            mSpeeds = mSpeeds.slice(1, null);
        }
        var sum = 0.0;
        for (var i = 0; i < mSpeeds.size(); i++) {
            sum += mSpeeds[i];
        }
        mPace = Logic.paceSec(sum / mSpeeds.size());
    }

    hidden function readStep() as Void {
        var si = null;
        try {
            si = Activity.getCurrentWorkoutStep();
        } catch (e) {
            StepLog.line("FEHLER " + e.getErrorMessage());
        }
        applyStep(si);
    }

    function applyStep(si as Activity.WorkoutStepInfo?) as Void {
        if (si == null) {
            clearStep();
            return;
        }
        var step = pickStep(si);
        mInWorkout = true;
        mLabel = intensityName(si.intensity);
        if (step == null) {
            mKind = KIND_NONE;
            mDurType = -1;
            return;
        }
        var dv = step.durationValue;
        mDurType = step.durationType;
        mDurValue = dv != null ? dv : 0;
        var target = Logic.decodeTarget(step.targetType, step.targetValueLow, step.targetValueHigh, mZones);
        mKind = target[0];
        mLeft = target[1];
        mRight = target[2];

        var sig = "int=" + si.intensity + " dt=" + step.durationType + " dv=" + step.durationValue
            + " tt=" + step.targetType + " lo=" + step.targetValueLow + " hi=" + step.targetValueHigh;
        if (!sig.equals(mSignature)) {
            // Sicherheitsnetz, falls der Schrittwechsel nicht gemeldet wurde
            if (mTimer - mStepTimer > 3000) {
                mStepTimer = mTimer;
                mStepDist = mDist;
            }
            mSignature = sig;
            StepLog.line(sig + " -> art=" + mKind + " " + mLeft + "/" + mRight);
        }
    }

    hidden function pickStep(si as Activity.WorkoutStepInfo) as Activity.WorkoutStep? {
        var raw = si.step;
        if (raw instanceof Activity.WorkoutIntervalStep) {
            return si.intensity == Activity.WORKOUT_INTENSITY_REST ? raw.restStep : raw.activeStep;
        }
        return raw;
    }

    hidden function clearStep() as Void {
        mInWorkout = false;
        mLabel = "";
        mKind = KIND_NONE;
        mDurType = -1;
        mSignature = "";
    }

    hidden function intensityName(i as Number?) as String {
        if (i == Activity.WORKOUT_INTENSITY_WARMUP) { return "Einlaufen"; }
        if (i == Activity.WORKOUT_INTENSITY_COOLDOWN) { return "Auslaufen"; }
        if (i == Activity.WORKOUT_INTENSITY_REST) { return "Pause"; }
        if (i == Activity.WORKOUT_INTENSITY_RECOVERY) { return "Erholung"; }
        return "Lauf";
    }

    // ---------- Zeichnen ----------

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        var showPace = mKind == KIND_PACE;
        var main = showPace ? mPace : mHr;
        var mainText = showPace ? paceText() : hrText();
        var color = Graphics.COLOR_WHITE;
        if (mKind != KIND_NONE && main != null) {
            var j = Logic.judge(mKind, mLeft, mRight, main);
            color = j < 0 ? C_BELOW : (j > 0 ? C_ABOVE : C_IN);
        }

        if (dc.getHeight() < dc.getWidth() * 0.8) {
            // Feld liegt auf einer Seite mit mehreren Feldern: nur der Hauptwert
            text(dc, dc.getWidth() / 2, dc.getHeight() / 2, Graphics.FONT_NUMBER_MILD, mainText, color);
            return;
        }

        drawGauge(dc, main);
        if (mLabel.length() > 0) {
            text(dc, x(227), x(74), mFSmall, mLabel, C_DIM);
        }
        text(dc, x(227), x(141), mFBig, mainText, color);
        text(dc, x(227), x(217), mFText, targetLine(), Graphics.COLOR_WHITE);

        drawRest(dc);

        dc.setColor(C_LINE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(x(70), x(324), x(384), x(324));
        dc.drawLine(x(227), x(334), x(227), x(422));
        var cad = mCadence;
        text(dc, x(150), x(362), mFSide, cad != null ? cad.toString() : "--", CADENCE_COLORS[Logic.cadenceZone(cad)]);
        text(dc, x(168), x(412), mFSmall, "spm", C_DIM);
        text(dc, x(304), x(362), mFSide, showPace ? hrText() : paceText(), Graphics.COLOR_WHITE);
        text(dc, x(286), x(412), mFSmall, showPace ? "bpm" : "/km", C_DIM);
    }

    hidden function x(v as Number) as Number {
        return Math.round(v * mS).toNumber();
    }

    hidden function text(dc as Dc, px as Number, py as Number, f as FontType, s as String, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px, py, f, s, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    hidden function paceText() as String {
        var p = mPace;
        return p != null ? Logic.clock(p) : "--:--";
    }

    hidden function hrText() as String {
        var h = mHr;
        return h != null ? h.toString() : "--";
    }

    // Unter dem grossen Wert: Zielbereich, ohne Ziel die aktuelle Pulszone
    hidden function targetLine() as String {
        if (mKind != KIND_NONE) {
            return Logic.rangeText(mKind, mLeft, mRight);
        }
        var h = mHr;
        var z = mZones;
        return h != null && z != null ? "Puls Z" + Logic.zoneOf(z, h) : "Puls";
    }

    // [Beschriftung, Wert]: Rest des Schritts, bei offenen Schritten die Zeit darin,
    // ohne Workout die Gesamtzeit
    function restText() as Array<String> {
        var label = "Zeit";
        var elapsed = (mTimer - mStepTimer) / 1000;
        var value = Logic.clock(mInWorkout ? elapsed : mTimer / 1000);
        if (mInWorkout && mDurType == Activity.WORKOUT_STEP_DURATION_TIME) {
            label = "noch";
            value = Logic.clock(mDurValue.toNumber() - elapsed);
        } else if (mInWorkout && mDurType == Activity.WORKOUT_STEP_DURATION_DISTANCE) {
            label = "noch";
            value = Logic.distance(mDurValue - (mDist - mStepDist));
        }
        return [label, value] as Array<String>;
    }

    hidden function drawRest(dc as Dc) as Void {
        var rest = restText();
        var label = rest[0];
        var value = rest[1];
        // Beschriftung und Wert zusammen mittig setzen
        var gap = x(10);
        var wl = dc.getTextWidthInPixels(label, mFSmall);
        var wv = dc.getTextWidthInPixels(value, mFRest);
        var left = (dc.getWidth() - wl - gap - wv) / 2;
        text(dc, left + wl / 2, x(290), mFSmall, label, C_DIM);
        text(dc, left + wl + gap + wv / 2, x(277), mFRest, value, Graphics.COLOR_WHITE);
    }

    hidden function drawGauge(dc as Dc, main as Number?) as Void {
        var f = null;
        if (mKind != KIND_NONE) {
            // Zielzone immer breit und hell, daneben leuchtet nur die Seite, auf der man liegt
            var side = main != null ? Logic.judge(mKind, mLeft, mRight, main) : 0;
            segment(dc, 0.0, Logic.G_LO, side < 0 ? C_BELOW : dim(C_BELOW), false);
            segment(dc, Logic.G_LO, Logic.G_HI, C_IN, true);
            segment(dc, Logic.G_HI, 1.0, side > 0 ? C_ABOVE : dim(C_ABOVE), false);
            if (main != null) {
                f = Logic.needle(mKind, mLeft, mRight, main);
            }
        } else {
            var z = mZones;
            var active = main != null && z != null ? Logic.zoneOf(z, main) - 1 : -1;
            for (var i = 0; i < 5; i++) {
                segment(dc, i / 5.0, (i + 1) / 5.0, i == active ? ZONE_COLORS[i] : dim(ZONE_COLORS[i]), false);
            }
            if (main != null && z != null) {
                f = Logic.zoneNeedle(z, main);
            }
        }
        if (f != null) {
            needle(dc, f);
        }
    }

    // Farbe auf 28 % Helligkeit
    hidden function dim(c as Number) as Number {
        var r = ((c >> 16) & 0xFF) * 28 / 100;
        var g = ((c >> 8) & 0xFF) * 28 / 100;
        var b = (c & 0xFF) * 28 / 100;
        return (r << 16) | (g << 8) | b;
    }

    // Kleine Luecke zwischen den Abschnitten
    hidden function segment(dc as Dc, from as Float, to as Float, color as Number, wide as Boolean) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(x(wide ? 34 : 14));
        dc.drawArc(x(227), x(227), x(wide ? 204 : 214), Graphics.ARC_CLOCKWISE,
            ARC_START - ARC_SPAN * from - 0.8, ARC_START - ARC_SPAN * to + 0.8);
    }

    // Weisser Zeiger mit schwarzem Rand quer ueber der Skala
    hidden function needle(dc as Dc, f as Float) as Void {
        var a = Math.toRadians(ARC_START - ARC_SPAN * f);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(wedge(a, 168, 225, 21));
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(wedge(a, 176, 224, 14));
    }

    hidden function wedge(a as Decimal, rTip as Number, rBase as Number, half as Number) as Array<Point2D> {
        var c = Math.cos(a);
        var s = Math.sin(a);
        var cx = 227.0;
        return [
            [(cx + rTip * c) * mS, (cx - rTip * s) * mS],
            [(cx + rBase * c - half * s) * mS, (cx - rBase * s - half * c) * mS],
            [(cx + rBase * c + half * s) * mS, (cx - rBase * s + half * c) * mS]
        ] as Array<Point2D>;
    }
}
