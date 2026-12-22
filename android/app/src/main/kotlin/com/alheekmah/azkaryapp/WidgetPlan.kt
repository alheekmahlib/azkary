package com.alheekmah.azkaryapp

import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/** ما يكتبه `widget_plan.dart` / What `widget_plan.dart` writes */
class WidgetPlan private constructor(private val json: JSONObject) {
    val isRtl: Boolean get() = json.optBoolean("rtl", true)
    val label: String get() = json.optString("label")

    fun wird(now: Long): JSONObject? = current("wirds", now)
    fun dhikr(now: Long): JSONObject? = current("dhikrs", now)

    /** متى يتغير ما يُعرض / When what is shown changes next */
    fun nextChange(now: Long): Long? = (moments("wirds") + moments("dhikrs"))
        .map { it.getLong("at") }.filter { it > now }.minOrNull()

    private fun current(key: String, now: Long): JSONObject? {
        val all = moments(key)
        return all.lastOrNull { it.getLong("at") <= now } ?: all.firstOrNull()
    }

    private fun moments(key: String): List<JSONObject> {
        val moments = json.optJSONArray(key) ?: JSONArray()
        return (0 until moments.length()).map(moments::getJSONObject)
    }

    companion object {
        fun load(data: SharedPreferences): WidgetPlan? = try {
            data.getString("plan", null)?.let { WidgetPlan(JSONObject(it)) }
        } catch (_: JSONException) {
            null
        }
    }
}
