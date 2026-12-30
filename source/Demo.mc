import Toybox.Activity;
import Toybox.Lang;
import Toybox.System;

(:nodemo)
module Demo {
    function fill(v as TachoView) as Boolean {
        return false;
    }
}

// Beispielsituationen, Wechsel alle 6 Sekunden
(:demo)
module Demo {
    function fill(v as TachoView) as Boolean {
        var n = (System.getTimer() / 6000) % 6;
        v.mZones = [100, 120, 140, 160, 180, 200] as Array<Number>;
        v.mInWorkout = true;
        v.mStepTimer = 0;
        v.mStepDist = 0.0;
        v.mTimer = 151000;
        v.mDist = 560.0;
        v.mCadence = 178;
        v.mHr = 161;
        v.mPace = 271;
        v.mLabel = "Lauf";
        set(v, KIND_PACE, 274, 268, Activity.WORKOUT_STEP_DURATION_DISTANCE, 1200);
        if (n == 1) {
            v.mPace = 283;
            v.mCadence = 162;
        } else if (n == 2) {
            v.mPace = 262;
            v.mCadence = 186;
            v.mHr = 168;
        } else if (n == 3) {
            v.mPace = 352;
            v.mHr = 131;
            v.mCadence = 168;
            v.mTimer = 725000;
            set(v, KIND_HR, 121, 140, Activity.WORKOUT_STEP_DURATION_TIME, 2100);
        } else if (n == 4) {
            v.mLabel = "Erholung";
            v.mPace = 585;
            v.mHr = 149;
            v.mCadence = 112;
            v.mTimer = 38000;
            set(v, KIND_NONE, 0, 0, Activity.WORKOUT_STEP_DURATION_OPEN, 0);
        } else if (n == 5) {
            v.mLabel = "";
            v.mInWorkout = false;
            v.mPace = null;
            v.mHr = 188;
            v.mCadence = 148;
            v.mTimer = 4354000;
            set(v, KIND_NONE, 0, 0, -1, 0);
        }
        return true;
    }

    function set(v as TachoView, kind as Number, left as Number, right as Number, durType as Number, dur as Number) as Void {
        v.mKind = kind;
        v.mLeft = left;
        v.mRight = right;
        v.mDurType = durType;
        v.mDurValue = dur;
    }
}
