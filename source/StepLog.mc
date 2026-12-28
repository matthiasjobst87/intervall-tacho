import Toybox.Lang;
import Toybox.System;

// Schreibt die Rohdaten der Schritte nach GARMIN/Apps/LOGS/intervalltacho.TXT,
// aber nur, wenn diese Datei auf der Uhr angelegt ist.
module StepLog {
    var mLast as Number = 0;

    function line(s as String) as Void {
        System.println(s);
    }

    function values(v as TachoView) as Void {
        if (v.mTimer - mLast >= 60000 || v.mTimer < mLast) {
            mLast = v.mTimer;
            line("t=" + v.mTimer / 1000 + " m=" + v.mDist.toNumber() + " pace=" + v.mPace + " hf=" + v.mHr + " spm=" + v.mCadence);
        }
    }
}
