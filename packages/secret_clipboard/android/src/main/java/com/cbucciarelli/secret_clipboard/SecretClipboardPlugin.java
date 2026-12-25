package com.cbucciarelli.secret_clipboard;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.os.PersistableBundle;
import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Copies a secret to the clipboard with the application context: writing needs no Activity and no focus, so it works
 * from the engine that runs a notification's button too. Dart's side: lib/secret_clipboard.dart.
 */
public class SecretClipboardPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    /** ClipDescription.EXTRA_IS_SENSITIVE, a constant only from API 33; older systems ignore it. */
    private static final String IS_SENSITIVE = "android.content.extra.IS_SENSITIVE";

    private MethodChannel channel;
    private Context context;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "it.postino/secret_clipboard");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        channel = null;
        context = null;
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (!call.method.equals("copy") || !(call.arguments instanceof String)) {
            result.notImplemented();
            return;
        }
        try {
            // No label: the system may show it.
            ClipData clip = ClipData.newPlainText("", (String) call.arguments);
            PersistableBundle extras = new PersistableBundle();
            extras.putBoolean(IS_SENSITIVE, true);
            clip.getDescription().setExtras(extras);
            ((ClipboardManager) context.getSystemService(Context.CLIPBOARD_SERVICE)).setPrimaryClip(clip);
            result.success(null);
        } catch (RuntimeException e) {
            // The class only: the message may quote the text.
            result.error("failed", e.getClass().getSimpleName(), null);
        }
    }
}
