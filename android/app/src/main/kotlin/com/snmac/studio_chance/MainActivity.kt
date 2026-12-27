package com.snmac.studio_chance

import android.os.Build
import android.os.Bundle
import android.window.SplashScreenView
import androidx.annotation.RequiresApi
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Android 12부터 OS가 실행 화면을 걷을 때 로고를 먼저 흐리게 없앤다. 같은 로고를 그린
        // Flutter 스플래시로 바로 이어지도록 이 애니메이션을 쓰지 않는다
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener(::handOverToFlutterSplash)
        }
        super.onCreate(savedInstanceState)
    }

    /**
     * 실행 화면의 로고를 Flutter 스플래시보다 작게 그리는 기기가 있다(Galaxy S10 5G, Android 12는 절반).
     * 그대로 걷으면 로고가 갑자기 커지므로 같은 크기까지 키운 뒤 걷는다. 크기가 같으면 바로 걷는다
     */
    @RequiresApi(Build.VERSION_CODES.S)
    private fun handOverToFlutterSplash(splash: SplashScreenView) {
        val icon = splash.iconView
        if (icon == null || icon.width == 0) {
            splash.remove()
            return
        }
        val scale = SPLASH_ICON_DP * resources.displayMetrics.density / icon.width
        if (scale < 1.01f) {
            splash.remove()
            return
        }
        icon.animate()
            .scaleX(scale)
            .scaleY(scale)
            .setDuration(SPLASH_ZOOM_MS)
            .withEndAction { splash.remove() }
    }

    private companion object {
        /** 아이콘 배경을 지정하지 않은 실행 화면에서 아이콘 뷰의 표준 크기 */
        const val SPLASH_ICON_DP = 192f
        const val SPLASH_ZOOM_MS = 150L
    }
}
