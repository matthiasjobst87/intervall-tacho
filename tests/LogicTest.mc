import Toybox.Activity;
import Toybox.Lang;
import Toybox.Test;

const TEST_ZONES = [100, 120, 140, 160, 180, 200] as Array<Number>;

function same(a as Array<Number>, b as Array<Number>) as Boolean {
    return a[0] == b[0] && a[1] == b[1] && a[2] == b[2];
}

(:test)
function paceTargets(logger as Test.Logger) as Boolean {
    var t = Activity.WORKOUT_STEP_TARGET_SPEED;
    var want = [KIND_PACE, 274, 268] as Array<Number>;
    return same(Logic.decodeTarget(t, 1000.0 / 274, 1000.0 / 268, null), want)
        && same(Logic.decodeTarget(t, 3650, 3731, null), want)
        && same(Logic.decodeTarget(t, 3731, 3650, null), want)
        && Logic.decodeTarget(t, 0, 0, null)[0] == KIND_NONE;
}

(:test)
function hrTargets(logger as Test.Logger) as Boolean {
    var t = Activity.WORKOUT_STEP_TARGET_HEART_RATE;
    var z2 = [KIND_HR, 121, 140] as Array<Number>;
    return same(Logic.decodeTarget(t, 221, 240, TEST_ZONES), z2)
        && same(Logic.decodeTarget(t, 2, 0, TEST_ZONES), z2)
        && same(Logic.decodeTarget(t, 2, 2, TEST_ZONES), z2)
        && same(Logic.decodeTarget(t, 70, 80, TEST_ZONES), [KIND_HR, 140, 160] as Array<Number>)
        && Logic.decodeTarget(t, 0, 0, TEST_ZONES)[0] == KIND_NONE
        && Logic.decodeTarget(Activity.WORKOUT_STEP_TARGET_OPEN, 0, 0, TEST_ZONES)[0] == KIND_NONE;
}

(:test)
function judging(logger as Test.Logger) as Boolean {
    return Logic.judge(KIND_PACE, 274, 268, 274) == 0
        && Logic.judge(KIND_PACE, 274, 268, 275) == -1
        && Logic.judge(KIND_PACE, 274, 268, 267) == 1
        && Logic.judge(KIND_HR, 121, 140, 120) == -1
        && Logic.judge(KIND_HR, 121, 140, 140) == 0
        && Logic.judge(KIND_HR, 121, 140, 141) == 1;
}

(:test)
function needles(logger as Test.Logger) as Boolean {
    var mid = Logic.needle(KIND_PACE, 274, 268, 271);
    var slow = Logic.needle(KIND_PACE, 274, 268, 284);
    var fast = Logic.needle(KIND_PACE, 274, 268, 200);
    logger.debug(mid + " " + slow + " " + fast);
    return (mid - 0.5).abs() < 0.01 && slow > 0.1 && slow < 0.2 && fast == 1.0
        && Logic.needle(KIND_HR, 121, 140, 60) == 0.0
        && Logic.zoneNeedle(TEST_ZONES, 80) == 0.0
        && Logic.zoneNeedle(TEST_ZONES, 200) == 1.0
        && Logic.zoneOf(TEST_ZONES, 130) == 2 && Logic.zoneOf(TEST_ZONES, 185) == 5;
}

(:test)
function formats(logger as Test.Logger) as Boolean {
    return Logic.clock(268).equals("4:28") && Logic.clock(4354).equals("1:12:34") && Logic.clock(-3).equals("0:00")
        && Logic.distance(632.4).equals("640 m") && Logic.distance(1195).equals("1,20 km") && Logic.distance(-5).equals("0 m")
        && Logic.rangeText(KIND_PACE, 274, 268).equals("4:28–4:34 /km");
}

(:test)
function cadenceZones(logger as Test.Logger) as Boolean {
    var spm = [0, 129, 130, 152, 153, 163, 164, 173, 174, 183, 184] as Array<Number>;
    var want = [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5] as Array<Number>;
    for (var i = 0; i < spm.size(); i++) {
        if (Logic.cadenceZone(spm[i]) != want[i]) {
            logger.debug("falsch bei " + spm[i]);
            return false;
        }
    }
    return Logic.cadenceZone(null) == 0;
}