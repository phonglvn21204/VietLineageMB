import java.awt.Color
import java.awt.RenderingHints
import java.awt.image.BufferedImage
import javax.imageio.ImageIO
import org.gradle.api.file.DirectoryProperty
import org.gradle.api.file.RegularFileProperty
import org.gradle.api.tasks.InputFile
import org.gradle.api.tasks.OutputDirectory
import org.gradle.api.tasks.TaskAction

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.vietlineage.vietlineage_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.vietlineage.vietlineage_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// Generate native-only variants from the committed Web logo. No plugin or
// downloaded artwork; the original Flutter/Web asset remains byte-identical.
abstract class GenerateBrandResources : DefaultTask() {
    @get:InputFile
    abstract val logo: RegularFileProperty

    @get:OutputDirectory
    abstract val outputDir: DirectoryProperty

    @TaskAction
    fun generate() {
        val original = ImageIO.read(logo.get().asFile)
            ?: error("Unable to decode VietLineage logo")
        val mark = BufferedImage(original.width, original.height, BufferedImage.TYPE_INT_ARGB)
        var left = original.width
        var top = original.height
        var right = -1
        var bottom = -1
        // Retain the chromatic green/gold mark, removing neutral light pixels (a baked-in
        // checkerboard or a cream tile). Pixels that are already transparent in the logo stay
        // transparent: they are stored as black, which the dark-pixel rule would make opaque.
        for (y in 0 until original.height) {
            for (x in 0 until original.width) {
                val rgb = original.getRGB(x, y)
                val sourceAlpha = rgb ushr 24
                val r = rgb shr 16 and 255
                val g = rgb shr 8 and 255
                val b = rgb and 255
                val chroma = maxOf(r, g, b) - minOf(r, g, b)
                val keep = if (maxOf(r, g, b) < 140) 255
                    else ((chroma - 8) * 255 / 24).coerceIn(0, 255)
                val alpha = keep * sourceAlpha / 255
                mark.setRGB(x, y, (alpha shl 24) or (rgb and 0xFFFFFF))
                if (alpha > 32) {
                    left = minOf(left, x)
                    top = minOf(top, y)
                    right = maxOf(right, x)
                    bottom = maxOf(bottom, y)
                }
            }
        }
        check(right >= left && bottom >= top) { "Empty VietLineage mark" }
        val crop = mark.getSubimage(left, top, right - left + 1, bottom - top + 1)
        val paper = Color(0xF5F0E6)
        val root = outputDir.get().asFile
        root.deleteRecursively()

        fun render(folder: String, name: String, size: Int, markSize: Int, background: Boolean, round: Boolean = false) {
            val image = BufferedImage(size, size, BufferedImage.TYPE_INT_ARGB)
            val canvas = image.createGraphics()
            try {
                canvas.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON)
                canvas.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BICUBIC)
                if (background) {
                    canvas.color = paper
                    if (round) canvas.fillOval(0, 0, size, size)
                    else canvas.fillRect(0, 0, size, size)
                }
                val scale = markSize.toDouble() / maxOf(crop.width, crop.height)
                val width = (crop.width * scale).toInt().coerceAtLeast(1)
                val height = (crop.height * scale).toInt().coerceAtLeast(1)
                canvas.drawImage(crop, (size - width) / 2, (size - height) / 2, width, height, null)
            } finally {
                canvas.dispose()
            }
            val destination = root.resolve(folder).resolve("$name.png")
            destination.parentFile.mkdirs()
            check(ImageIO.write(image, "png", destination)) { "PNG encoder unavailable" }
        }

        for ((density, factor) in listOf("mdpi" to 1.0, "hdpi" to 1.5, "xhdpi" to 2.0, "xxhdpi" to 3.0, "xxxhdpi" to 4.0)) {
            fun px(dp: Int) = (dp * factor).toInt()
            render("mipmap-$density", "brand_launcher", px(48), px(36), true)
            render("mipmap-$density", "brand_launcher_round", px(48), px(32), true, round = true)
            // 46dp square fits the 66dp diameter adaptive-icon safe zone.
            render("drawable-$density", "brand_foreground", px(108), px(46), false)
            render("drawable-$density", "brand_splash", px(96), px(80), false)
            // Android 12 no-background splash: 288dp canvas, 192dp safe circle.
            render("drawable-$density", "brand_splash_v31", px(288), px(132), false)
        }
    }
}

androidComponents {
    onVariants(selector().all()) { variant ->
        val variantName = variant.name.replaceFirstChar { it.uppercaseChar() }
        val generate = tasks.register<GenerateBrandResources>("generate${variantName}BrandResources") {
            logo.set(layout.projectDirectory.file("../../assets/brand/stitch-logo.png"))
            outputDir.set(layout.buildDirectory.dir("generated/brandRes/${variant.name}"))
        }
        variant.sources.res?.addGeneratedSourceDirectory(generate, GenerateBrandResources::outputDir)
    }
}
