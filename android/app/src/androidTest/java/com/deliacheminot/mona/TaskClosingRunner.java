package com.deliacheminot.mona;

import android.app.ActivityManager;
import android.app.ActivityManager.AppTask;
import android.os.Bundle;
import pl.leancode.patrol.PatrolJUnitRunner;

/** @agent claude-opus-5-6 */
public class TaskClosingRunner extends PatrolJUnitRunner {
    @Override
    public void finish(int resultCode, Bundle results) {
        for (AppTask task : getTargetContext().getSystemService(ActivityManager.class).getAppTasks()) {
            task.finishAndRemoveTask();
        }
        super.finish(resultCode, results);
    }
}
