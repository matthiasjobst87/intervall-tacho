import Toybox.Activity;
import Toybox.Lang;
import Toybox.Test;

function makeStep(intensity as Activity.WorkoutIntensity, dt as Activity.WorkoutStepDurationType, dv as Number,
        tt as Activity.WorkoutStepTargetType, lo as Number, hi as Number) as Activity.WorkoutStepInfo {
    var st = new Activity.WorkoutStep();
    st.durationType = dt;
    st.durationValue = dv;
    st.targetType = tt;
    st.targetValueLow = lo;
    st.targetValueHigh = hi;
    var si = new Activity.WorkoutStepInfo();
    si.intensity = intensity;
    si.step = st;
    return si;
}

// Durchlauf: Einlaufen nach Zeit mit Puls, 1200 m mit Pace, offene Erholung, Ende des Workouts
(:test)
function stepSequence(logger as Test.Logger) as Boolean {
    var v = new TachoView();
    v.mZones = [100, 120, 140, 160, 180, 200] as Array<Number>;

    v.mTimer = 0;
    v.applyStep(makeStep(Activity.WORKOUT_INTENSITY_WARMUP, Activity.WORKOUT_STEP_DURATION_TIME, 600,
        Activity.WORKOUT_STEP_TARGET_HEART_RATE, 221, 240));
    v.mTimer = 90000;
    var r = v.restText();
    logger.debug(v.mLabel + " " + r[0] + " " + r[1]);
    Test.assertEqual("noch", r[0]);
    Test.assertEqual("8:30", r[1]);
    Test.assertEqual(KIND_HR, v.mKind);

    // Neuer Schritt ohne vorherige Meldung der Uhr: Zaehler muss trotzdem neu starten
    v.mTimer = 600000;
    v.mDist = 1750.0;
    var pace = makeStep(Activity.WORKOUT_INTENSITY_ACTIVE, Activity.WORKOUT_STEP_DURATION_DISTANCE, 1200,
        Activity.WORKOUT_STEP_TARGET_SPEED, 3650, 3731);
    v.applyStep(pace);
    v.mTimer = 750000;
    v.mDist = 2310.0;
    v.applyStep(pace);
    r = v.restText();
    logger.debug(v.mLabel + " " + r[0] + " " + r[1]);
    Test.assertEqual("640 m", r[1]);
    Test.assertEqual(KIND_PACE, v.mKind);
    Test.assertEqual(274, v.mLeft);
    Test.assertEqual(268, v.mRight);

    v.mTimer = 920000;
    v.applyStep(makeStep(Activity.WORKOUT_INTENSITY_RECOVERY, Activity.WORKOUT_STEP_DURATION_OPEN, 0,
        Activity.WORKOUT_STEP_TARGET_OPEN, 0, 0));
    v.mTimer = 958000;
    r = v.restText();
    logger.debug(v.mLabel + " " + r[0] + " " + r[1]);
    Test.assertEqual("Zeit", r[0]);
    Test.assertEqual("0:38", r[1]);
    Test.assertEqual(KIND_NONE, v.mKind);

    v.applyStep(null);
    r = v.restText();
    Test.assertEqual("15:58", r[1]);
    return !v.mInWorkout;
}
