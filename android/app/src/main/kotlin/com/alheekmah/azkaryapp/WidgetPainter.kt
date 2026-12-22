package com.alheekmah.azkaryapp

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import org.json.JSONObject
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.roundToInt

/** ألوان أوقات اليوم من app_colors.dart / The day's palettes of app_colors.dart */
enum class Palette(background: Long, text: Long, muted: Long, accent: Long) {
    FAJR(0xFFE9EDF0, 0xFF1F2E3A, 0xFF52626E, 0xFF3A5F7D),
    DAY(0xFFF5EFE7, 0xFF263A29, 0xFF5A6656, 0xFF41644A),
    EVENING(0xFFF3E3D3, 0xFF3B2418, 0xFF705444, 0xFFA3481F),
    NIGHT(0xFF16211B, 0xFFEDE6D8, 0xFFA9B5A6, 0xFF8DB596);

    val background = background.toInt()
    val text = text.toInt()
    val muted = muted.toInt()
    val accent = accent.toInt()

    companion object {
        /** null حين تتبع الألوان النظام / Null when colours follow the system */
        fun named(name: String?): Palette? = entries.find { it.name.equals(name, ignoreCase = true) }
    }
}

/**
 * يرسم الودجت صورة كاملة، فقوالب الودجت لا تعرف خطوط التطبيق ولا خط المصحف
 * Draws a widget as one picture: widget layouts cannot use the app's fonts
 *
 * المقاسات بوحدة dp كما في التصميم / Sizes are in dp, as in the design
 */
class WidgetPainter(
    private val context: Context,
    private val width: Float,
    private val height: Float,
    private val palette: Palette,
    private val isRtl: Boolean,
) {
    private val scale = min(context.resources.displayMetrics.density, 3f)
    private val bitmap = Bitmap.createBitmap(
        (width * scale).roundToInt().coerceAtLeast(1),
        (height * scale).roundToInt().coerceAtLeast(1),
        Bitmap.Config.ARGB_8888,
    )
    private val canvas = Canvas(bitmap).apply {
        scale(scale, scale)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = palette.background }
        val radius = cornerRadius()
        drawRoundRect(
            0f, 0f, this@WidgetPainter.width, this@WidgetPainter.height, radius, radius, paint
        )
    }

    fun wird(wird: JSONObject, label: String): Bitmap {
        val title = wird.getString("title")
        val count = wird.getString("count")
        val action = wird.optString("action")
        val progress = wird.getDouble("progress")
        if (width < 220 || width < height * 1.4f) {
            val inner = width - 32
            val countText = text(count, 13f, palette.muted, inner)
            val titleText = text(title, 16f, palette.text, inner, bold = true, lines = 2)
            val countTop = height - 16 - countText.height
            val titleTop = countTop - 3 - titleText.height
            val logoWidth = min(inner, (titleTop - 16 - 8) * 20 / 9)
            if (logoWidth > 40) {
                logo(progress, if (isRtl) width - 16 - logoWidth else 16f, 16f, logoWidth)
            }
            titleText.draw(16f, titleTop)
            countText.draw(16f, countTop)
            return bitmap
        }
        val logoWidth = min(132f, width * .39f)
        val inner = width - 40 - 20 - logoWidth
        val lines = listOfNotNull(
            text(label, 13f, palette.muted, inner) to 0f,
            text(title, 20f, palette.text, inner, bold = true, lines = 2) to 4f,
            text(count, 16f, palette.text, inner) to 4f,
            if (action.isEmpty()) null
            else text(action, 13f, palette.accent, inner, bold = true) to 10f,
        )
        var top = (height - lines.sumOf { (it.first.height + it.second).toDouble() }.toFloat()) / 2
        for ((line, gap) in lines) {
            top += gap
            line.draw(if (isRtl) 40 + logoWidth else 20f, top)
            top += line.height
        }
        logo(
            progress, if (isRtl) 20f else width - 20 - logoWidth,
            (height - logoWidth * 9 / 20) / 2, logoWidth,
        )
        return bitmap
    }

    fun dhikr(dhikr: JSONObject): Bitmap {
        val inner = width - 40
        val place = text(dhikr.getString("place"), 13f, palette.muted, inner)
        val ayah = ayah(dhikr.getString("text"), inner, height - 28 - place.height - 4)
        val top = (height - place.height - 4 - ayah.height) / 2
        place.draw(20f, top)
        ayah.draw(20f, top + place.height + 4)
        return bitmap
    }

    fun message(message: String): Bitmap {
        val text = text(message, 13f, palette.muted, width - 32, lines = 3, centered = true)
        val logoWidth = min(126f, width - 32)
        val top = (height - logoWidth * 9 / 20 - 12 - text.height) / 2
        logo(1.0, (width - logoWidth) / 2, top, logoWidth)
        text.draw(16f, top + logoWidth * 9 / 20 + 12)
        return bitmap
    }

    private fun logo(progress: Double, left: Float, top: Float, logoWidth: Float) {
        val cell = logoWidth / 20
        val cells = KufiLogo.cells
        val filled = (progress.coerceIn(0.0, 1.0) * cells.size).roundToInt()
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        for ((index, square) in cells.withIndex()) {
            val isFilled = index < filled
            paint.color = when {
                !isFilled -> palette.muted
                square.isAccent -> palette.accent
                else -> palette.text
            }
            if (!isFilled) paint.alpha = 140
            val half = cell * (if (isFilled) 1.05f else .34f) / 2
            val x = left + (square.x + .5f) * cell
            val y = top + (square.y + .5f) * cell
            canvas.drawRect(x - half, y - half, x + half, y + half, paint)
        }
    }

    private fun Layout.draw(left: Float, top: Float) {
        canvas.save()
        canvas.translate(left, top)
        draw(canvas)
        canvas.restore()
    }

    /** يصغر الخط حتى يتسع السطر / The font shrinks until the text fits */
    private fun text(
        text: String, size: Float, color: Int, width: Float,
        bold: Boolean = false, lines: Int = 1, centered: Boolean = false,
    ): StaticLayout {
        val font = if (bold) Fonts.bold(context) else Fonts.regular(context)
        var current = size
        while (true) {
            val layout = layout(text, font, current, color, width, isRtl, 1f, centered)
            if (layout.lineCount <= lines || current <= size * .6f) return layout
            current -= .5f
        }
    }

    /** آية كاملة دائماً، ولو صغر الخط / Always the whole ayah, however small */
    private fun ayah(text: String, width: Float, height: Float): StaticLayout {
        val font = Fonts.quran(context)
        val drawn = if (AyahNumbers.areReversed(font)) AyahNumbers.reverse(text) else text
        var size = 23f
        while (true) {
            val layout =
                layout(drawn, font, size, palette.text, width, true, 1.08f, false)
            if (layout.height <= height || size <= 6) return layout
            size -= .5f
        }
    }

    private fun layout(
        text: String, font: Typeface, size: Float, color: Int, width: Float,
        rtl: Boolean, spacing: Float, centered: Boolean,
    ): StaticLayout {
        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = font
            textSize = size
            this.color = color
            isLinearText = true
        }
        return StaticLayout.Builder.obtain(text, 0, text.length, paint, width.toInt())
            .setAlignment(
                if (centered) Layout.Alignment.ALIGN_CENTER else Layout.Alignment.ALIGN_NORMAL
            )
            .setTextDirection(
                if (rtl) TextDirectionHeuristics.RTL else TextDirectionHeuristics.LTR
            )
            .setLineSpacing(0f, spacing)
            .setIncludePad(false)
            .build()
    }

    private fun cornerRadius(): Float =
        if (Build.VERSION.SDK_INT >= 31) {
            context.resources.getDimension(android.R.dimen.system_app_widget_background_radius) /
                context.resources.displayMetrics.density
        } else {
            22f
        }

    /** خطوط التطبيق نفسها من أصول Flutter / The app's own fonts, from its assets */
    private object Fonts {
        private const val KUFAM = "flutter_assets/assets/fonts/Kufam-VariableFont_wght.ttf"
        private const val QURAN = "flutter_assets/assets/fonts/UthmanicHafs_V20.ttf"
        private val cache = mutableMapOf<String, Typeface>()

        fun regular(context: Context) = load(context, KUFAM)
        fun quran(context: Context) = load(context, QURAN)

        // أوزان الخط المتغير من أندرويد 8 / Variable weights need Android 8
        fun bold(context: Context) =
            if (Build.VERSION.SDK_INT >= 26) {
                cache.getOrPut("bold") {
                    Typeface.Builder(context.assets, KUFAM)
                        .setFontVariationSettings("'wght' 600").build() ?: regular(context)
                }
            } else {
                cache.getOrPut("bold") { Typeface.create(regular(context), Typeface.BOLD) }
            }

        private fun load(context: Context, path: String) =
            cache.getOrPut(path) { Typeface.createFromAsset(context.assets, path) }
    }
}

/**
 * رقم الآية رمز واحد في خط المصحف، وأندرويد القديم يعكس خاناته قبل أن يجمعها
 * فتظهر ٨٧ كأنها ٧٨. يُفحص الجهاز نفسه لأن الإصدارات المتأثرة غير محصورة
 * An ayah number is one glyph in the Quran font, and older Androids reverse its
 * digits before joining them, showing 87 as 78. The device itself is checked,
 * as the versions affected are not known for certain
 */
object AyahNumbers {
    private const val SIZE = 128
    private val numbers = Regex("[٠-٩]{2,}")
    private var reversed: Boolean? = null

    fun reverse(text: String) = numbers.replace(text) { it.value.reversed() }

    /** في «١٣» الثلاثة أثقل حبراً، ومكانها اليمين / In "13" the 3 is heavier, on the right */
    fun areReversed(font: Typeface): Boolean = reversed ?: run {
        val bitmap = Bitmap.createBitmap(SIZE * 2, SIZE * 2, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = font
            textSize = SIZE.toFloat()
        }
        Canvas(bitmap).drawText("١٣", SIZE / 2f, SIZE * 1.5f, paint)
        val pixels = IntArray(bitmap.width * bitmap.height)
        bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        val ink = pixels.indices.filter { pixels[it] ushr 24 > 127 }
        val xs = ink.map { it % bitmap.width }
        val ys = ink.map { it / bitmap.width }
        if (ink.isEmpty()) return@run false
        // ما داخل الزخرفة وحده / Only what is inside the ornament
        val width = xs.max() - xs.min()
        val height = ys.max() - ys.min()
        val middle = xs.min() + width / 2
        val digits = ink.indices.filter {
            abs(xs[it] - middle) < width * .3f &&
                abs(ys[it] - ys.min() - height / 2) < height * .2f
        }
        digits.count { xs[it] < middle } > digits.count { xs[it] > middle }
    }.also { reversed = it }
}
